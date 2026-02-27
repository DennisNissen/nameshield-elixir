defmodule Nameshield.ClientTest do
  use ExUnit.Case, async: true

  alias Nameshield.Client

  describe "new/1" do
    test "uses production URL by default" do
      client = Client.new(token: "test-token")
      assert client.base_url == "https://api.nameshield.net"
      assert client.token == "test-token"
    end

    test "uses OTE URL when environment is :ote" do
      client = Client.new(token: "test-token", environment: :ote)
      assert client.base_url == "https://ote-api.nameshield.net"
    end

    test "allows overriding base_url directly" do
      client = Client.new(token: "test-token", base_url: "http://localhost:4000")
      assert client.base_url == "http://localhost:4000"
    end

    test "passes through req_options" do
      client = Client.new(token: "t", req_options: [receive_timeout: 60_000])
      assert client.req_options == [receive_timeout: 60_000]
    end

    test "merges application env config with opts" do
      # opts should override application env
      Application.put_env(:nameshield, :token, "env-token")
      Application.put_env(:nameshield, :environment, :ote)

      client = Client.new(token: "override-token")
      assert client.token == "override-token"
      assert client.base_url == "https://ote-api.nameshield.net"
    after
      Application.delete_env(:nameshield, :token)
      Application.delete_env(:nameshield, :environment)
    end

    test "uses application env when no opts provided" do
      Application.put_env(:nameshield, :token, "env-token")

      client = Client.new()
      assert client.token == "env-token"
      assert client.base_url == "https://api.nameshield.net"
    after
      Application.delete_env(:nameshield, :token)
    end

    test "defaults to empty req_options" do
      client = Client.new(token: "t")
      assert client.req_options == []
    end

    test "base_url takes precedence over environment" do
      client = Client.new(token: "t", environment: :ote, base_url: "http://custom.local")
      assert client.base_url == "http://custom.local"
    end

    test "unknown environment defaults to production URL" do
      client = Client.new(token: "t", environment: :staging)
      assert client.base_url == "https://api.nameshield.net"
    end
  end

  describe "request/2" do
    test "makes successful GET request" do
      plug = fn conn ->
        assert Plug.Conn.get_req_header(conn, "authorization") == ["Bearer test-token"]
        assert conn.method == "GET"
        assert conn.request_path == "/registrar/v2/domains/example.com/check"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Ok", data: %{available: true}}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:ok, data} = Client.get(client, "/registrar/v2/domains/example.com/check")

      assert data == %{"available" => true}
    end

    test "makes successful POST request with JSON body" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["domain"] == "example.com"
        assert conn.method == "POST"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Domain name created."}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:ok, data} = Client.post(client, "/registrar/v2/domains", %{domain: "example.com"})

      assert data == %{message: "Domain name created."}
    end

    test "returns error tuple for 4xx responses" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(401, Jason.encode!(%{message: "Unauthorized"}))
      end

      client = Client.new(token: "bad-token", req_options: [plug: plug])
      {:error, error} = Client.get(client, "/registrar/v2/domains")

      assert error.status == 401
      assert error.message == "Unauthorized"
    end

    test "returns error tuple for 5xx responses" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(500, Jason.encode!(%{message: "Internal Server Error"}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:error, error} = Client.get(client, "/registrar/v2/domains")

      assert error.status == 500
    end

    test "makes successful PUT request" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["email"] == "new@test.com"
        assert conn.method == "PUT"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Updated."}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:ok, data} = Client.put(client, "/registrar/v1/contacts/NSINT-1", %{email: "new@test.com"})
      assert data == %{message: "Updated."}
    end

    test "makes successful DELETE request" do
      plug = fn conn ->
        assert conn.method == "DELETE"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Deleted."}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:ok, data} = Client.delete(client, "/registrar/v2/poll/123")
      assert data == %{message: "Deleted."}
    end

    test "makes DELETE request with body" do
      plug = fn conn ->
        assert conn.method == "DELETE"
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["abandonType"] == "NOW"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Ok"}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])

      {:ok, data} =
        Client.delete(client, "/registrar/v2/domains/example.com", %{"abandonType" => "NOW"}, [])

      assert data == %{message: "Ok"}
    end

    test "sends authorization header with Bearer token" do
      plug = fn conn ->
        [auth] = Plug.Conn.get_req_header(conn, "authorization")
        assert auth == "Bearer my-secret-token"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Ok", data: %{}}))
      end

      client = Client.new(token: "my-secret-token", req_options: [plug: plug])
      {:ok, _} = Client.get(client, "/registrar/v2/domains")
    end

    test "returns error for 403 forbidden" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(403, Jason.encode!(%{message: "Forbidden"}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:error, error} = Client.get(client, "/registrar/v2/domains")
      assert error.status == 403
      assert error.message == "Forbidden"
    end

    test "returns error for 404 not found" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Not found"}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:error, error} = Client.get(client, "/registrar/v2/domains/nonexistent.com")
      assert error.status == 404
    end

    test "returns error for 422 validation error with detailed errors" do
      plug = fn conn ->
        body = %{
          message: "Validation failed",
          errors: [
            %{code: "DOMAIN_INVALID", message: "Invalid domain format"},
            %{code: "PERIOD_INVALID", message: "Period must be between 1 and 10"}
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(422, Jason.encode!(body))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:error, error} = Client.post(client, "/registrar/v2/domains", %{domain: "bad"})

      assert error.status == 422
      assert error.message == "Validation failed"
      assert length(error.errors) == 2
    end

    test "returns error for 409 conflict" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(409, Jason.encode!(%{message: "Domain already exists"}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:error, error} = Client.post(client, "/registrar/v2/domains", %{domain: "taken.com"})
      assert error.status == 409
    end

    test "passes query params" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["domain_searched"] == "example"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Ok", data: []}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:ok, _} = Client.get(client, "/registrar/v2/domains", query: [domain_searched: "example"])
    end

    test "makes successful PUT request with JSON body" do
      plug = fn conn ->
        assert conn.method == "PUT"
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["ttl"] == 3600

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Updated"}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:ok, data} = Client.put(client, "/dns/v4/zones/example.com/soa", %{ttl: 3600})

      assert data == %{message: "Updated"}
    end

    test "makes DELETE request without body" do
      plug = fn conn ->
        assert conn.method == "DELETE"
        assert conn.request_path == "/dns/v4/zones/example.com"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Deleted"}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:ok, data} = Client.delete(client, "/dns/v4/zones/example.com")

      assert data == %{message: "Deleted"}
    end

    test "makes DELETE request with body" do
      plug = fn conn ->
        assert conn.method == "DELETE"
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["reason"] == "decommissioned"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Deleted"}))
      end

      client = Client.new(token: "test-token", req_options: [plug: plug])
      {:ok, data} = Client.delete(client, "/path", %{reason: "decommissioned"}, [])

      assert data == %{message: "Deleted"}
    end
  end
end
