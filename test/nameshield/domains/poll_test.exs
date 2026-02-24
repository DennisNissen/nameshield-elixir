defmodule Nameshield.Domains.PollTest do
  use ExUnit.Case, async: true

  alias Nameshield.Client
  alias Nameshield.Domains.Poll

  defp client_with_plug(plug) do
    Client.new(token: "test-token", req_options: [plug: plug])
  end

  describe "list/1" do
    test "retrieves poll messages" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/registrar/v2/poll"

        body = %{
          message: "Ok",
          data: [
            %{
              id: 123,
              date: "2025-01-15T10:30:00Z",
              customerId: 42,
              action: "TRANSFER",
              type: "DOMAIN",
              objectId: "example.com",
              name: "example.com",
              message: "Transfer completed",
              details: %{status: "completed"}
            }
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, messages} = Poll.list(client)

      assert length(messages) == 1
      [msg] = messages
      assert msg.id == 123
      assert msg.action == "TRANSFER"
      assert msg.customer_id == 42
      assert msg.name == "example.com"
    end

    test "returns empty list when no messages" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Ok", data: []}))
      end

      client = client_with_plug(plug)
      {:ok, messages} = Poll.list(client)
      assert messages == []
    end
  end

  describe "delete/2" do
    test "deletes a poll message and returns :ok" do
      plug = fn conn ->
        assert conn.method == "DELETE"
        assert conn.request_path == "/registrar/v2/poll/123"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Poll message deleted."}))
      end

      client = client_with_plug(plug)
      assert :ok = Poll.delete(client, 123)
    end

    test "returns error for nonexistent message" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Poll.delete(client, 999)
      assert error.status == 404
    end
  end
end
