defmodule Nameshield.Domains.Gluerecords do
  @moduledoc """
  Gluerecord management for the Nameshield Domains API.

  Gluerecords associate a hostname with IP addresses at the registry level.
  """

  alias Nameshield.Client
  alias Nameshield.Domains.Schemas.Gluerecord

  @doc """
  Lists all gluerecords for a domain.

  ## Example

      {:ok, gluerecords} = Nameshield.Domains.Gluerecords.list(client, "example.com")
  """
  @spec list(Client.t(), String.t()) :: {:ok, [Gluerecord.t()]} | {:error, Nameshield.Error.t()}
  def list(%Client{} = client, domain) when is_binary(domain) do
    Client.get(client, base_path(domain), schema: Gluerecord)
  end

  @doc """
  Creates a new gluerecord for a domain.

  ## Params

    * `name` - Gluerecord hostname (required)
    * `ipv4` - List of IPv4 addresses
    * `ipv6` - List of IPv6 addresses

  ## Example

      Nameshield.Domains.Gluerecords.create(client, "example.com", %{
        name: "ns1.example.com",
        ipv4: ["192.0.2.1"],
        ipv6: ["2001:db8::1"]
      })
  """
  @spec create(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def create(%Client{} = client, domain, params) when is_binary(domain) and is_map(params) do
    Client.post(client, base_path(domain), params)
  end

  @doc """
  Gets a specific gluerecord by hostname.

  ## Example

      {:ok, gluerecord} = Nameshield.Domains.Gluerecords.get(client, "example.com", "ns1.example.com")
  """
  @spec get(Client.t(), String.t(), String.t()) ::
          {:ok, Gluerecord.t()} | {:error, Nameshield.Error.t()}
  def get(%Client{} = client, domain, hostname)
      when is_binary(domain) and is_binary(hostname) do
    Client.get(client, "#{base_path(domain)}/#{hostname}", schema: Gluerecord)
  end

  @doc """
  Updates a gluerecord's IP addresses.

  ## Params

    * `ipv4` - List of IPv4 addresses
    * `ipv6` - List of IPv6 addresses

  ## Example

      Nameshield.Domains.Gluerecords.update(client, "example.com", "ns1.example.com", %{
        ipv4: ["192.0.2.2"]
      })
  """
  @spec update(Client.t(), String.t(), String.t(), map()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def update(%Client{} = client, domain, hostname, params)
      when is_binary(domain) and is_binary(hostname) and is_map(params) do
    Client.put(client, "#{base_path(domain)}/#{hostname}", params)
  end

  @doc """
  Deletes a gluerecord.

  ## Example

      Nameshield.Domains.Gluerecords.delete(client, "example.com", "ns1.example.com")
  """
  @spec delete(Client.t(), String.t(), String.t()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def delete(%Client{} = client, domain, hostname)
      when is_binary(domain) and is_binary(hostname) do
    Client.delete(client, "#{base_path(domain)}/#{hostname}")
  end

  @doc """
  Retries a failed gluerecord operation.

  ## Example

      Nameshield.Domains.Gluerecords.retry(client, "example.com", "ns1.example.com")
  """
  @spec retry(Client.t(), String.t(), String.t()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def retry(%Client{} = client, domain, hostname)
      when is_binary(domain) and is_binary(hostname) do
    Client.post(client, "#{base_path(domain)}/#{hostname}/retry", %{})
  end

  defp base_path(domain), do: "/registrar/v2/domains/#{domain}/gluerecords"
end
