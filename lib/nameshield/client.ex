defmodule Nameshield.Client do
  @moduledoc """
  HTTP client for the Nameshield API.

  Uses `Req` under the hood. Build a client with `Nameshield.client/1` and pass
  it to any API function.
  """

  alias Nameshield.{Error, Response}

  @production_url "https://api.nameshield.net"
  @ote_url "https://ote-api.nameshield.net"

  @type t :: %__MODULE__{
          base_url: String.t(),
          token: String.t(),
          req_options: keyword()
        }

  defstruct [:base_url, :token, req_options: []]

  @doc """
  Creates a new client struct.

  Options are resolved in this order:
  1. Explicit opts passed to this function
  2. Application config under `:nameshield`
  """
  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    config = Application.get_all_env(:nameshield)
    merged = Keyword.merge(config, opts)

    token = Keyword.get(merged, :token)
    environment = Keyword.get(merged, :environment, :production)

    base_url =
      Keyword.get_lazy(merged, :base_url, fn ->
        case environment do
          :ote -> @ote_url
          _production -> @production_url
        end
      end)

    %__MODULE__{
      base_url: base_url,
      token: token,
      req_options: Keyword.get(merged, :req_options, [])
    }
  end

  @doc false
  @spec request(t(), keyword()) :: {:ok, any()} | {:error, Error.t()}
  def request(%__MODULE__{} = client, opts) do
    method = Keyword.fetch!(opts, :method)
    path = Keyword.fetch!(opts, :path)
    schema = Keyword.get(opts, :schema)
    body = Keyword.get(opts, :body)
    query = Keyword.get(opts, :query)

    req_opts =
      [
        method: method,
        url: client.base_url <> path,
        headers: [{"authorization", "Bearer #{client.token}"}]
      ]
      |> then(fn opts -> if body, do: Keyword.put(opts, :json, body), else: opts end)
      |> then(fn opts -> if query, do: Keyword.put(opts, :params, query), else: opts end)
      |> Keyword.merge(client.req_options)

    req_opts
    |> Req.new()
    |> Req.request()
    |> Response.handle(schema)
  end

  @doc false
  def get(client, path, opts \\ []) do
    request(client, Keyword.merge(opts, method: :get, path: path))
  end

  @doc false
  def post(client, path, body, opts \\ []) do
    request(client, Keyword.merge(opts, method: :post, path: path, body: body))
  end

  @doc false
  def put(client, path, body, opts \\ []) do
    request(client, Keyword.merge(opts, method: :put, path: path, body: body))
  end

  @doc false
  def delete(client, path, opts \\ []) do
    request(client, Keyword.merge(opts, method: :delete, path: path))
  end

  @doc false
  def delete(client, path, body, opts) do
    request(client, Keyword.merge(opts, method: :delete, path: path, body: body))
  end
end
