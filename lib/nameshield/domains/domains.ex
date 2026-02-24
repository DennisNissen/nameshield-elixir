defmodule Nameshield.Domains do
  @moduledoc """
  Domain lifecycle management for the Nameshield API.

  Handles domain registration, transfer, renewal, restoration, updates,
  deletion, availability checks, and portfolio search.
  """

  alias Nameshield.Client
  alias Nameshield.Domains.Schemas.{Domain, DomainCheck, Nameserver}

  @base_path "/registrar/v2/domains"

  @doc """
  Searches domains in your portfolio.

  ## Options

    * `domain_searched` - Domain name pattern to search for
    * `status` - Filter by status
    * `include_scope` - Include scope information
    * `with_bastion` - Filter by bastion status

  ## Example

      {:ok, domains} = Nameshield.Domains.search(client, domain_searched: "example")
  """
  @spec search(Client.t(), keyword()) :: {:ok, [Domain.t()]} | {:error, Nameshield.Error.t()}
  def search(%Client{} = client, opts \\ []) do
    query = build_search_query(opts)
    Client.get(client, @base_path, query: query, schema: Domain)
  end

  @doc """
  Creates (registers) a new domain.

  ## Required params

    * `domain` - Domain name (punycode for multilingual domains)

  ## Optional params

    * `command_date` - Delayed execution date (Y-m-d format)
    * `period` - Registration years (1-10)
    * `owner` - Owner contact handle
    * `admin` - Admin contact handle
    * `tech` - Tech contact handle
    * `nameservers` - List of nameserver maps or `Nameserver` structs
    * `auth_info` - Authorization code
    * `language` - ISO 639-1 code for multilingual domains
    * `tm_notice_xml` - Trademark notice (requires `tm_notice_date`)
    * `tm_notice_date` - Trademark date (requires `tm_notice_xml`)
    * `addons` - Extension-specific parameters

  ## Example

      Nameshield.Domains.create(client, %{
        domain: "example.com",
        period: 1,
        owner: "NSINT-1234",
        nameservers: [
          %{name: "ns1.example.com", primary: true},
          %{name: "ns2.example.com"}
        ]
      })
  """
  @spec create(Client.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def create(%Client{} = client, params) when is_map(params) do
    body = to_domain_params(params)
    Client.post(client, @base_path, body)
  end

  @doc """
  Retrieves detailed information about a domain.

  ## Example

      {:ok, domain} = Nameshield.Domains.get(client, "example.com")
      domain.expiration_date  #=> "2025-12-31"
  """
  @spec get(Client.t(), String.t()) :: {:ok, Domain.t()} | {:error, Nameshield.Error.t()}
  def get(%Client{} = client, domain) when is_binary(domain) do
    Client.get(client, "#{@base_path}/#{domain}", schema: Domain)
  end

  @doc """
  Updates a domain's configuration.

  ## Optional params

    * `admin` - Admin contact handle
    * `tech` - Tech contact handle
    * `nameservers` - List of nameserver maps or `Nameserver` structs
    * `auth_info` - New authorization code
    * `language` - ISO 639-1 code
    * `addons` - Extension-specific parameters

  ## Example

      Nameshield.Domains.update(client, "example.com", %{
        nameservers: [
          %{name: "ns1.new.com", primary: true},
          %{name: "ns2.new.com"}
        ]
      })
  """
  @spec update(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def update(%Client{} = client, domain, params) when is_binary(domain) and is_map(params) do
    body = to_domain_params(params)
    Client.put(client, "#{@base_path}/#{domain}", body)
  end

  @doc """
  Deletes (abandons) a domain.

  ## Options

    * `abandon_type` - `"NOW"`, `"CANCEL"`, or `"ATDATE"`
    * `abandon_date` - Date for `"ATDATE"` type (Y-m-d format)

  ## Example

      Nameshield.Domains.delete(client, "example.com")
      Nameshield.Domains.delete(client, "example.com", %{abandon_type: "ATDATE", abandon_date: "2025-06-01"})
  """
  @spec delete(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def delete(%Client{} = client, domain, params \\ %{}) when is_binary(domain) do
    body =
      params
      |> Map.new(fn {key, value} ->
        case key do
          :abandon_type -> {"abandonType", value}
          :abandon_date -> {"abandonDate", value}
          key -> {to_string(key), value}
        end
      end)

    if body == %{} do
      Client.delete(client, "#{@base_path}/#{domain}")
    else
      Client.delete(client, "#{@base_path}/#{domain}", body, [])
    end
  end

  @doc """
  Initiates a domain transfer.

  Accepts the same params as `create/2`.

  ## Example

      Nameshield.Domains.transfer(client, %{
        domain: "example.com",
        auth_info: "AUTH-CODE-123",
        owner: "NSINT-1234"
      })
  """
  @spec transfer(Client.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def transfer(%Client{} = client, params) when is_map(params) do
    body = to_domain_params(params)
    Client.post(client, "#{@base_path}/transfer", body)
  end

  @doc """
  Renews a domain.

  ## Required params

    * `expiry_date` - Current expiry date in Y-m-d format

  ## Optional params

    * `period` - Renewal years (1-10)

  ## Example

      Nameshield.Domains.renew(client, "example.com", %{expiry_date: "2025-12-31", period: 1})
  """
  @spec renew(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def renew(%Client{} = client, domain, params) when is_binary(domain) and is_map(params) do
    body =
      params
      |> Map.new(fn {key, value} ->
        case key do
          :expiry_date -> {"expiryDate", value}
          :period -> {"period", value}
          key -> {to_string(key), value}
        end
      end)

    Client.post(client, "#{@base_path}/#{domain}/renew", body)
  end

  @doc """
  Restores a deleted domain.

  ## Example

      Nameshield.Domains.restore(client, "example.com")
  """
  @spec restore(Client.t(), String.t()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def restore(%Client{} = client, domain) when is_binary(domain) do
    Client.post(client, "#{@base_path}/#{domain}/restore", %{})
  end

  @doc """
  Checks domain availability.

  ## Example

      {:ok, check} = Nameshield.Domains.check(client, "example.com")
      check.available   #=> true
      check.premium     #=> false
  """
  @spec check(Client.t(), String.t()) :: {:ok, DomainCheck.t()} | {:error, Nameshield.Error.t()}
  def check(%Client{} = client, domain) when is_binary(domain) do
    Client.get(client, "#{@base_path}/#{domain}/check", schema: DomainCheck)
  end

  # Converts Elixir-style snake_case params to API camelCase.
  defp to_domain_params(params) do
    key_mapping = %{
      domain: "domain",
      command_date: "commandDate",
      period: "period",
      owner: "owner",
      admin: "admin",
      tech: "tech",
      nameservers: "nameservers",
      auth_info: "authInfo",
      language: "language",
      tm_notice_xml: "tmNoticeXml",
      tm_notice_date: "tmNoticeDate",
      addons: "addons"
    }

    params
    |> Enum.reduce(%{}, fn {key, value}, acc ->
      api_key = Map.get(key_mapping, key, to_string(key))
      value = if api_key == "nameservers", do: serialize_nameservers(value), else: value
      Map.put(acc, api_key, value)
    end)
  end

  defp serialize_nameservers(nameservers) when is_list(nameservers) do
    Enum.map(nameservers, fn
      %Nameserver{} = ns -> Nameserver.to_json(ns)
      map when is_map(map) -> map
    end)
  end

  defp serialize_nameservers(other), do: other

  defp build_search_query(opts) do
    mapping = %{
      domain_searched: "domain_searched",
      status: "status",
      include_scope: "include_scope",
      with_bastion: "with_bastion"
    }

    opts
    |> Enum.reduce([], fn {key, value}, acc ->
      query_key = Map.get(mapping, key, to_string(key))
      [{query_key, value} | acc]
    end)
    |> Enum.reverse()
  end
end
