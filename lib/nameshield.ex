defmodule Nameshield do
  @moduledoc """
  Elixir client for the Nameshield API.

  ## Quick Start

      client = Nameshield.client(token: "my-bearer-token")

      # Use the OTE (test) environment
      client = Nameshield.client(token: "my-token", environment: :ote)

      # Check domain availability
      {:ok, check} = Nameshield.Domains.check(client, "example.com")

      # Search domains in wallet
      {:ok, domains} = Nameshield.Domains.search(client, domain_searched: "example")

  ## Configuration

  You can configure defaults in your application config:

      config :nameshield,
        token: "my-bearer-token",
        environment: :production

  Or pass options directly when creating a client:

      Nameshield.client(token: "my-token", environment: :ote)
  """

  alias Nameshield.Client

  @doc """
  Creates a new API client.

  ## Options

    * `:token` - Bearer token for authentication (required)
    * `:environment` - `:production` (default) or `:ote` for the test environment
    * `:base_url` - Override the base URL directly (takes precedence over `:environment`)
    * `:req_options` - Additional options passed to `Req.new/1`

  """
  @spec client(keyword()) :: Client.t()
  def client(opts \\ []) do
    Client.new(opts)
  end
end
