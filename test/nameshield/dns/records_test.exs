defmodule Nameshield.DNS.RecordsTest do
  use ExUnit.Case, async: true

  alias Nameshield.Client
  alias Nameshield.DNS.Records

  defp client_with_plug(plug) do
    Client.new(token: "test-token", req_options: [plug: plug])
  end

  describe "list/3" do
    test "lists records for a zone with pagination" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/dns/v4/zones/example.com/records"

        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["type"] == "A"

        body = %{
          message: "OK",
          data: %{
            total: 2,
            limit: 100,
            offset: 0,
            results: [
              %{id: 1, name: "www", type: "A", data: "192.0.2.1", ttl: 3600},
              %{id: 2, name: "mail", type: "A", data: "192.0.2.2", ttl: 3600}
            ]
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, page} = Records.list(client, "example.com", type: "A")

      assert page.total == 2
      assert page.limit == 100
      assert page.offset == 0
      assert length(page.results) == 2
      assert hd(page.results).name == "www"
      assert hd(page.results).type == "A"
    end

    test "handles empty results" do
      plug = fn conn ->
        body = %{message: "OK", data: %{total: 0, limit: 100, offset: 0, results: []}}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, page} = Records.list(client, "example.com")

      assert page.total == 0
      assert page.results == []
    end
  end

  describe "list_all/2" do
    test "lists records across all zones" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/dns/v4/zones/records"

        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["zone"] == "example.com"

        body = %{
          message: "OK",
          data: %{
            total: 1,
            limit: 100,
            offset: 0,
            results: [
              %{id: 1, zone: "example.com", name: "www", type: "A", data: "192.0.2.1"}
            ]
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, page} = Records.list_all(client, zone: "example.com")

      assert page.total == 1
      assert hd(page.results).zone == "example.com"
    end
  end

  describe "create/3" do
    test "creates a DNS record" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/dns/v4/zones/example.com/records"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["name"] == "www"
        assert decoded["type"] == "A"
        assert decoded["data"] == "192.0.2.1"
        assert decoded["ttl"] == 3600

        resp = %{
          message: "Created",
          data: %{
            id: 42,
            zone: "example.com",
            name: "www",
            type: "A",
            data: "192.0.2.1",
            ttl: 3600
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(resp))
      end

      client = client_with_plug(plug)

      {:ok, record} =
        Records.create(client, "example.com", %{
          name: "www",
          type: "A",
          data: "192.0.2.1",
          ttl: 3600
        })

      assert record.id == 42
      assert record.name == "www"
    end

    test "creates a record with tags and routing" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert length(decoded["tags"]) == 1
        assert hd(decoded["tags"])["tag"] == "env"
        assert decoded["routing"]["policy"] == "weighted"

        resp = %{
          message: "Created",
          data: %{id: 43, name: "api", type: "A", data: "192.0.2.10"}
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(resp))
      end

      client = client_with_plug(plug)

      {:ok, record} =
        Records.create(client, "example.com", %{
          name: "api",
          type: "A",
          data: "192.0.2.10",
          tags: [%{tag: "env", value: "prod"}],
          routing: %{policy: "weighted", weight: 50}
        })

      assert record.id == 43
    end

    test "creates a record with Tag structs" do
      alias Nameshield.DNS.Schemas.Tag

      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert length(decoded["tags"]) == 1
        assert hd(decoded["tags"])["tag"] == "env"
        assert hd(decoded["tags"])["value"] == "staging"

        resp = %{
          message: "Created",
          data: %{id: 44, name: "api", type: "A", data: "10.0.0.1"}
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(resp))
      end

      client = client_with_plug(plug)

      {:ok, record} =
        Records.create(client, "example.com", %{
          name: "api",
          type: "A",
          data: "10.0.0.1",
          tags: [%Tag{tag: "env", value: "staging"}]
        })

      assert record.id == 44
    end
  end

  describe "update/4" do
    test "updates a DNS record" do
      plug = fn conn ->
        assert conn.method == "PUT"
        assert conn.request_path == "/dns/v4/zones/example.com/records/42"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["data"] == "192.0.2.99"
        assert decoded["ttl"] == 7200

        resp = %{
          message: "OK",
          data: %{id: 42, name: "www", type: "A", data: "192.0.2.99", ttl: 7200}
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(resp))
      end

      client = client_with_plug(plug)

      {:ok, record} =
        Records.update(client, "example.com", 42, %{data: "192.0.2.99", ttl: 7200})

      assert record.data == "192.0.2.99"
      assert record.ttl == 7200
    end
  end

  describe "delete/3" do
    test "deletes a DNS record" do
      plug = fn conn ->
        assert conn.method == "DELETE"
        assert conn.request_path == "/dns/v4/zones/example.com/records/42"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Record deleted."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Records.delete(client, "example.com", 42)
      assert result.message == "Record deleted."
    end
  end

  describe "error handling" do
    test "returns error for validation failure" do
      plug = fn conn ->
        body = %{
          message: "Invalid record",
          errors: [%{code: "INVALID_TYPE", message: "Unsupported record type"}]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(400, Jason.encode!(body))
      end

      client = client_with_plug(plug)

      {:error, error} =
        Records.create(client, "example.com", %{name: "www", type: "INVALID", data: "x"})

      assert error.status == 400
      assert error.message == "Invalid record"
    end

    test "returns error for 401 unauthorized" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(401, Jason.encode!(%{message: "This token is invalid"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Records.list(client, "example.com")

      assert error.status == 401
      assert error.message == "This token is invalid"
    end

    test "returns error for 404 zone not found" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Zone not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Records.list(client, "nonexistent.com")

      assert error.status == 404
    end

    test "returns error for 500 internal server error" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(500, Jason.encode!(%{message: "Internal server error"}))
      end

      client = client_with_plug(plug)

      {:error, error} =
        Records.create(client, "example.com", %{name: "www", type: "A", data: "1.2.3.4"})

      assert error.status == 500
    end
  end
end
