defmodule Nameshield.Domains.Poll do
  @moduledoc """
  Poll message management for the Nameshield Domains API.

  Poll messages are notifications transmitted by domain registries about
  events affecting your domains (transfers, expirations, etc.).
  """

  alias Nameshield.Client
  alias Nameshield.Domains.Schemas.PollMessage

  @base_path "/registrar/v2/poll"

  @doc """
  Retrieves pending poll messages.

  ## Example

      {:ok, messages} = Nameshield.Domains.Poll.list(client)
  """
  @spec list(Client.t()) :: {:ok, [PollMessage.t()]} | {:error, Nameshield.Error.t()}
  def list(%Client{} = client) do
    Client.get(client, @base_path, schema: PollMessage)
  end

  @doc """
  Acknowledges and deletes a poll message by ID.

  ## Example

      :ok = Nameshield.Domains.Poll.delete(client, 12345)
  """
  @spec delete(Client.t(), integer() | String.t()) :: :ok | {:error, Nameshield.Error.t()}
  def delete(%Client{} = client, id) do
    case Client.delete(client, "#{@base_path}/#{id}") do
      {:ok, _} -> :ok
      error -> error
    end
  end
end
