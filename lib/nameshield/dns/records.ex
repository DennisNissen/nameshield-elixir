defmodule Nameshield.DNS.Records do
  @moduledoc """
  DNS record management for the Nameshield DNS API.

  Manages individual DNS records within zones, including creation,
  updates, deletion, and cross-zone search.
  """

  alias Nameshield.Client
  alias Nameshield.DNS.Schemas.{Record, Tag}

  @doc """
  Lists DNS records for a specific zone.

  ## Options

    * `limit` - Max results per page
    * `offset` - Pagination offset (default 0)
    * `sort` - Sort by `"name"` or `"type"` (default `"name"`)
    * `name` - Filter by record name
    * `type` - Filter by record type (A, AAAA, CNAME, MX, etc.)
    * `data` - Filter by record data
    * `comment` - Filter by comment
    * `tag` - Filter by tag name
    * `tag_value` - Filter by tag value
    * `show_updates` - Include pending updates (default false)

  ## Example

      {:ok, page} = Nameshield.DNS.Records.list(client, "example.com", type: "A")
      page.results  #=> [%Record{}, ...]
      page.total    #=> 42
  """
  @spec list(Client.t(), String.t(), keyword()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def list(%Client{} = client, zonename, opts \\ []) when is_binary(zonename) do
    query = build_query(opts)
    Client.get(client, "/dns/v4/zones/#{zonename}/records", query: query, schema: Record)
  end

  @doc """
  Lists DNS records across all zones.

  Accepts the same options as `list/3` plus:

    * `zone` - Filter by zone name
    * `customer_id` - Filter by customer ID
    * `include_subsidiaries` - Include subsidiary records (default true)

  ## Example

      {:ok, page} = Nameshield.DNS.Records.list_all(client, type: "MX")
  """
  @spec list_all(Client.t(), keyword()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def list_all(%Client{} = client, opts \\ []) do
    query = build_query(opts)
    Client.get(client, "/dns/v4/zones/records", query: query, schema: Record)
  end

  @doc """
  Creates a new DNS record in a zone.

  ## Params

    * `name` - Record name (required)
    * `type` - Record type, e.g. `"A"`, `"CNAME"`, `"MX"` (required)
    * `data` - Record data (required)
    * `ttl` - TTL in seconds (optional)
    * `comment` - Comment (optional)
    * `tags` - List of tag maps `[%{tag: "env", value: "prod"}]` (optional)
    * `routing` - Routing policy map `%{policy: "weighted", weight: 50}` (optional)

  ## Example

      Nameshield.DNS.Records.create(client, "example.com", %{
        name: "www",
        type: "A",
        data: "192.0.2.1",
        ttl: 3600
      })
  """
  @spec create(Client.t(), String.t(), map()) ::
          {:ok, Record.t()} | {:error, Nameshield.Error.t()}
  def create(%Client{} = client, zonename, params)
      when is_binary(zonename) and is_map(params) do
    body = to_record_params(params)
    Client.post(client, "/dns/v4/zones/#{zonename}/records", body, schema: Record)
  end

  @doc """
  Updates a DNS record.

  Accepts the same params as `create/3`.

  ## Example

      Nameshield.DNS.Records.update(client, "example.com", 123, %{
        data: "192.0.2.2",
        ttl: 7200
      })
  """
  @spec update(Client.t(), String.t(), integer(), map()) ::
          {:ok, Record.t()} | {:error, Nameshield.Error.t()}
  def update(%Client{} = client, zonename, id, params)
      when is_binary(zonename) and is_integer(id) and is_map(params) do
    body = to_record_params(params)
    Client.put(client, "/dns/v4/zones/#{zonename}/records/#{id}", body, schema: Record)
  end

  @doc """
  Deletes a DNS record.

  ## Example

      {:ok, _} = Nameshield.DNS.Records.delete(client, "example.com", 123)
  """
  @spec delete(Client.t(), String.t(), integer()) ::
          {:ok, map()} | {:error, Nameshield.Error.t()}
  def delete(%Client{} = client, zonename, id)
      when is_binary(zonename) and is_integer(id) do
    Client.delete(client, "/dns/v4/zones/#{zonename}/records/#{id}")
  end

  defp to_record_params(params) do
    params
    |> Enum.reduce(%{}, fn {key, value}, acc ->
      case key do
        :tags -> Map.put(acc, "tags", serialize_tags(value))
        key -> Map.put(acc, to_string(key), value)
      end
    end)
  end

  defp serialize_tags(tags) when is_list(tags) do
    Enum.map(tags, fn
      %Tag{} = t -> Tag.to_json(t)
      map when is_map(map) -> map
    end)
  end

  defp serialize_tags(other), do: other

  defp build_query(opts) do
    Enum.map(opts, fn {key, value} -> {to_string(key), value} end)
  end
end
