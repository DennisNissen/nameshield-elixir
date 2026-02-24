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
  end
end
