defmodule Nameshield.DNS.Zones do
  @moduledoc """
  Zone management for the Nameshield DNS API.

  Manages DNS zones including creation, export, import, SOA updates,
  and change validation/cancellation.
  """

  alias Nameshield.Client
  alias Nameshield.DNS.Schemas.Zone
  alias Nameshield.Domains.Schemas.Nameserver

  @base_path "/dns/v4/zones"

  @doc """
  Lists DNS zones.

  ## Options

    * `limit` - Max results per page (default 100, max 500)
    * `offset` - Pagination offset (default 0)
    * `sort` - Sort by `"name"` or `"id"` (default `"name"`)
    * `name` - Filter by zone name
    * `parent_zone` - Filter by parent zone
    * `status` - Filter by `"ACTIVE"` or `"WAITING_VALIDATION"`
    * `dnssec_status` - Filter by `"UNSECURED"`, `"SECURING"`, `"SECURED"`, or `"UNSECURING"`
    * `strategic` - Filter by strategic flag (boolean)
    * `customer_id` - Filter by customer ID
    * `include_subsidiaries` - Include subsidiary zones (default true)
    * `dns_hosting_only` - Filter DNS-hosting-only zones
    * `managed_primary_dns` - Filter managed primary DNS zones
    * `nameserver` - Filter by nameserver

  ## Example

      {:ok, zones} = Nameshield.DNS.Zones.list(client, name: "example.com")
  """
  @spec list(Client.t(), keyword()) :: {:ok, [Zone.t()]} | {:error, Nameshield.Error.t()}
  def list(%Client{} = client, opts \\ []) do
    query = build_query(opts)
    Client.get(client, @base_path, query: query, schema: Zone)
  end

  @doc """
  Creates a new DNS zone.

  ## Params

    * `name` - Zone name (required)
    * `customer_id` - Customer ID (optional)
    * `nameservers` - List of nameserver maps (optional)

  ## Example

      Nameshield.DNS.Zones.create(client, %{
        name: "example.com",
        nameservers: [
          %{name: "ns1.example.com", primary: true},
          %{name: "ns2.example.com"}
        ]
      })
  """
  @spec create(Client.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def create(%Client{} = client, params) when is_map(params) do
    body = to_zone_params(params)
    Client.post(client, @base_path, body)
  end

  @doc """
  Exports a single zone.

  Returns the zone details with optional content.

  ## Options

    * `show_updates` - Include pending updates (default false)
    * `show_zone_content` - Include zone records (default true)

  ## Example

      {:ok, zone} = Nameshield.DNS.Zones.get(client, "example.com")
  """
  @spec get(Client.t(), String.t(), keyword()) ::
          {:ok, Zone.t()} | {:error, Nameshield.Error.t()}
  def get(%Client{} = client, zonename, opts \\ []) when is_binary(zonename) do
    query = build_query(opts)
    Client.get(client, "#{@base_path}/#{zonename}", query: query, schema: Zone)
  end

  @doc """
  Updates a zone's nameservers and/or customer assignment.

  ## Params

    * `customer_id` - New customer ID
    * `nameservers` - New list of nameserver maps

  ## Example

      Nameshield.DNS.Zones.update(client, "example.com", %{
        nameservers: [%{name: "ns1.new.com", primary: true}]
      })
  """
  @spec update(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def update(%Client{} = client, zonename, params)
      when is_binary(zonename) and is_map(params) do
    body = to_zone_params(params)
    Client.put(client, "#{@base_path}/#{zonename}", body)
  end

  @doc """
  Deletes a DNS zone.

  ## Example

      {:ok, _} = Nameshield.DNS.Zones.delete(client, "example.com")
  """
  @spec delete(Client.t(), String.t()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def delete(%Client{} = client, zonename) when is_binary(zonename) do
    Client.delete(client, "#{@base_path}/#{zonename}")
  end

  @doc """
  Updates the SOA record for a zone.

  ## Params

    * `ttl` - SOA TTL in seconds (default 28800)
    * `soa` - SOA parameters map:
      * `email` - SOA email
      * `refresh` - Refresh interval (default 28800)
      * `retry` - Retry interval (default 7200)
      * `expire` - Expire interval (default 604800)
      * `minimum` - Minimum TTL (default 7200)

  ## Example

      Nameshield.DNS.Zones.update_soa(client, "example.com", %{
        ttl: 3600,
        soa: %{email: "admin@example.com", refresh: 3600}
      })
  """
  @spec update_soa(Client.t(), String.t(), map()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def update_soa(%Client{} = client, zonename, params)
      when is_binary(zonename) and is_map(params) do
    Client.put(client, "#{@base_path}/#{zonename}/soa", params)
  end

  @doc """
  Imports records into a zone (replaces all existing records).

  ## Params

    * `ttl` - Default TTL
    * `soa` - SOA parameters map
    * `records` - List of record maps

  ## Example

      Nameshield.DNS.Zones.import(client, "example.com", %{
        ttl: 3600,
        records: [%{name: "www", type: "A", data: "192.0.2.1"}]
      })
  """
  @spec import(Client.t(), String.t(), map(), keyword()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def import(%Client{} = client, zonename, params, opts \\ [])
      when is_binary(zonename) and is_map(params) do
    query = build_query(opts)
    Client.put(client, "#{@base_path}/#{zonename}/import", params, query: query)
  end

  @doc """
  Exports multiple zones.

  ## Options

    * `zonename` - Comma-separated zone names
    * `show_updates` - Include pending updates (default false)
    * `show_zone_content` - Include zone records (default true)

  ## Example

      {:ok, zones} = Nameshield.DNS.Zones.export(client, zonename: "example.com,example.org")
  """
  @spec export(Client.t(), keyword()) :: {:ok, [Zone.t()]} | {:error, Nameshield.Error.t()}
  def export(%Client{} = client, opts \\ []) do
    query = build_query(opts)
    Client.get(client, "#{@base_path}/export", query: query, schema: Zone)
  end

  @doc """
  Validates pending zone modifications and pushes them to production.

  ## Options

    * `include_other_users_changes` - Include other users' changes (default false)

  ## Example

      {:ok, _} = Nameshield.DNS.Zones.validate(client, "example.com")
  """
  @spec validate(Client.t(), String.t(), keyword()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def validate(%Client{} = client, zonename, opts \\ []) when is_binary(zonename) do
    query = build_query(opts)
    Client.post(client, "#{@base_path}/#{zonename}/validate", %{}, query: query)
  end

  @doc """
  Cancels pending zone modifications.

  ## Options

    * `include_other_users_changes` - Include other users' changes (default false)

  ## Example

      {:ok, _} = Nameshield.DNS.Zones.cancel(client, "example.com")
  """
  @spec cancel(Client.t(), String.t(), keyword()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def cancel(%Client{} = client, zonename, opts \\ []) when is_binary(zonename) do
    query = build_query(opts)
    Client.post(client, "#{@base_path}/#{zonename}/cancel", %{}, query: query)
  end

  defp to_zone_params(params) do
    params
    |> Enum.reduce(%{}, fn {key, value}, acc ->
      case key do
        :nameservers -> Map.put(acc, "nameservers", serialize_nameservers(value))
        :customer_id -> Map.put(acc, "customer_id", value)
        key -> Map.put(acc, to_string(key), value)
      end
    end)
  end

  defp serialize_nameservers(nameservers) when is_list(nameservers) do
    Enum.map(nameservers, fn
      %Nameserver{} = ns -> Nameserver.to_json(ns)
      map when is_map(map) -> map
    end)
  end

  defp serialize_nameservers(other), do: other

  defp build_query(opts) do
    Enum.map(opts, fn {key, value} -> {to_string(key), value} end)
  end
end
