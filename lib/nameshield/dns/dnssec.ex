defmodule Nameshield.DNS.DNSSEC do
  @moduledoc """
  DNSSEC management for the Nameshield DNS API.

  Enables/disables DNSSEC on zones and manages DNSSEC keys.
  """

  alias Nameshield.Client
  alias Nameshield.DNS.Schemas.DnssecKey

  @doc """
  Enables DNSSEC on a zone.

  ## Example

      {:ok, _} = Nameshield.DNS.DNSSEC.secure(client, "example.com")
  """
  @spec secure(Client.t(), String.t()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def secure(%Client{} = client, zonename) when is_binary(zonename) do
    Client.post(client, "/dns/v4/zones/#{zonename}/dnssec/secure", %{})
  end

  @doc """
  Disables DNSSEC on a zone.

  ## Example

      {:ok, _} = Nameshield.DNS.DNSSEC.unsecure(client, "example.com")
  """
  @spec unsecure(Client.t(), String.t()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def unsecure(%Client{} = client, zonename) when is_binary(zonename) do
    Client.post(client, "/dns/v4/zones/#{zonename}/dnssec/unsecure", %{})
  end

  @doc """
  Lists DNSSEC keys across all domains.

  ## Options

    * `limit` - Max results (default 100, max 500)
    * `offset` - Pagination offset (default 0)
    * `sort` - Sort by `"domain"`, `"published_at"`, or `"unpublished_at"`
    * `domain` - Filter by domain
    * `status` - Filter: `"PENDING_PUBLISH"`, `"PUBLISHED"`, `"PENDING_UNPUBLISH"`, `"UNPUBLISHED"`
    * `keytag` - Filter by keytag
    * `algorithm` - Filter by algorithm
    * `digest_type` - Filter by digest type
    * `customer_id` - Filter by customer ID
    * `include_subsidiaries` - Include subsidiaries (default true)

  ## Example

      {:ok, page} = Nameshield.DNS.DNSSEC.list_keys(client, status: "PUBLISHED")
      page.results  #=> [%DnssecKey{}, ...]
  """
  @spec list_keys(Client.t(), keyword()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def list_keys(%Client{} = client, opts \\ []) do
    query = build_query(opts)
    Client.get(client, "/dns/v4/dnssec/keys", query: query, schema: DnssecKey)
  end

  @doc """
  Lists DNSSEC keys for a specific zone.

  ## Options

    * `status` - Filter by key status

  ## Example

      {:ok, keys} = Nameshield.DNS.DNSSEC.list_zone_keys(client, "example.com")
  """
  @spec list_zone_keys(Client.t(), String.t(), keyword()) ::
          {:ok, [DnssecKey.t()]} | {:error, Nameshield.Error.t()}
  def list_zone_keys(%Client{} = client, zonename, opts \\ []) when is_binary(zonename) do
    query = build_query(opts)
    Client.get(client, "/dns/v4/zones/#{zonename}/dnssec/keys", query: query, schema: DnssecKey)
  end

  @doc """
  Publishes a DNSSEC key for a zone.

  ## Params

    * `public_key` - The public key string (required)
    * `algorithm` - Algorithm number, e.g. 13 (required)
    * `digest_type` - Digest type number, e.g. 2 (required)
    * `security_checks` - Run security checks (optional, boolean)

  ## Example

      {:ok, key} = Nameshield.DNS.DNSSEC.publish_key(client, "example.com", %{
        public_key: "AwEAA...",
        algorithm: 13,
        digest_type: 2
      })
  """
  @spec publish_key(Client.t(), String.t(), map()) ::
          {:ok, DnssecKey.t()} | {:error, Nameshield.Error.t()}
  def publish_key(%Client{} = client, zonename, params)
      when is_binary(zonename) and is_map(params) do
    query =
      params
      |> Enum.map(fn {key, value} -> {to_string(key), value} end)

    Client.post(client, "/dns/v4/zones/#{zonename}/dnssec/keys", %{},
      query: query,
      schema: DnssecKey
    )
  end

  @doc """
  Gets details of a specific DNSSEC key.

  ## Example

      {:ok, key} = Nameshield.DNS.DNSSEC.get_key(client, "example.com", 42)
  """
  @spec get_key(Client.t(), String.t(), integer()) ::
          {:ok, DnssecKey.t()} | {:error, Nameshield.Error.t()}
  def get_key(%Client{} = client, zonename, id)
      when is_binary(zonename) and is_integer(id) do
    Client.get(client, "/dns/v4/zones/#{zonename}/dnssec/keys/#{id}", schema: DnssecKey)
  end

  @doc """
  Unpublishes (deletes) a DNSSEC key.

  ## Example

      {:ok, _} = Nameshield.DNS.DNSSEC.unpublish_key(client, "example.com", 42)
  """
  @spec unpublish_key(Client.t(), String.t(), integer()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def unpublish_key(%Client{} = client, zonename, id)
      when is_binary(zonename) and is_integer(id) do
    Client.delete(client, "/dns/v4/zones/#{zonename}/dnssec/keys/#{id}")
  end

  defp build_query(opts) do
    Enum.map(opts, fn {key, value} -> {to_string(key), value} end)
  end
end
