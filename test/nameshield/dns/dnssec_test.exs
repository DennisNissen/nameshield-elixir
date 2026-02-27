defmodule Nameshield.DNS.DNSSECTest do
  use ExUnit.Case, async: true

  alias Nameshield.Client
  alias Nameshield.DNS.DNSSEC

  defp client_with_plug(plug) do
    Client.new(token: "test-token", req_options: [plug: plug])
  end

  describe "secure/2" do
    test "enables DNSSEC on a zone" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/dns/v4/zones/example.com/dnssec/secure"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "DNSSEC enabled."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = DNSSEC.secure(client, "example.com")
      assert result.message == "DNSSEC enabled."
    end
  end

  describe "unsecure/2" do
    test "disables DNSSEC on a zone" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/dns/v4/zones/example.com/dnssec/unsecure"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "DNSSEC disabled."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = DNSSEC.unsecure(client, "example.com")
      assert result.message == "DNSSEC disabled."
    end
  end

  describe "list_keys/2" do
    test "lists DNSSEC keys across all domains with pagination" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/dns/v4/dnssec/keys"

        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["status"] == "PUBLISHED"

        body = %{
          message: "OK",
          data: %{
            total: 1,
            limit: 100,
            offset: 0,
            results: [
              %{
                id: 42,
                domain: "example.com",
                keytag: 12345,
                algorithm: 13,
                digest_type: 2,
                status: "PUBLISHED"
              }
            ]
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, page} = DNSSEC.list_keys(client, status: "PUBLISHED")

      assert page.total == 1
      assert length(page.results) == 1
      assert hd(page.results).keytag == 12345
      assert hd(page.results).status == "PUBLISHED"
    end

    test "lists keys with default (empty) opts" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params == %{}

        body = %{message: "OK", data: %{total: 0, limit: 100, offset: 0, results: []}}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, page} = DNSSEC.list_keys(client)

      assert page.total == 0
      assert page.results == []
    end
  end

  describe "list_zone_keys/3" do
    test "lists DNSSEC keys for a specific zone" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/dns/v4/zones/example.com/dnssec/keys"

        body = %{
          message: "OK",
          data: [
            %{id: 42, domain: "example.com", status: "PUBLISHED", algorithm: 13},
            %{id: 43, domain: "example.com", status: "PENDING_PUBLISH", algorithm: 13}
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, keys} = DNSSEC.list_zone_keys(client, "example.com")

      assert length(keys) == 2
      assert hd(keys).id == 42
    end

    test "filters by status" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["status"] == "PUBLISHED"

        body = %{
          message: "OK",
          data: [%{id: 42, domain: "example.com", status: "PUBLISHED"}]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, keys} = DNSSEC.list_zone_keys(client, "example.com", status: "PUBLISHED")

      assert length(keys) == 1
    end
  end

  describe "publish_key/3" do
    test "publishes a DNSSEC key" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/dns/v4/zones/example.com/dnssec/keys"

        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["public_key"] == "AwEAAb..."
        assert conn.query_params["algorithm"] == "13"
        assert conn.query_params["digest_type"] == "2"

        body = %{
          message: "Created",
          data: %{
            id: 42,
            domain: "example.com",
            keytag: 12345,
            algorithm: 13,
            digest_type: 2,
            public_key: "AwEAAb...",
            status: "PENDING_PUBLISH"
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(body))
      end

      client = client_with_plug(plug)

      {:ok, key} =
        DNSSEC.publish_key(client, "example.com", %{
          public_key: "AwEAAb...",
          algorithm: 13,
          digest_type: 2
        })

      assert key.id == 42
      assert key.status == "PENDING_PUBLISH"
    end

    test "publishes a DNSSEC key with security_checks" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["security_checks"] == "true"
        assert conn.query_params["public_key"] == "AwEAAb..."

        body = %{
          message: "Created",
          data: %{id: 50, domain: "example.com", status: "PENDING_PUBLISH"}
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(body))
      end

      client = client_with_plug(plug)

      {:ok, key} =
        DNSSEC.publish_key(client, "example.com", %{
          public_key: "AwEAAb...",
          algorithm: 13,
          digest_type: 2,
          security_checks: true
        })

      assert key.id == 50
    end
  end

  describe "get_key/3" do
    test "gets a specific DNSSEC key" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/dns/v4/zones/example.com/dnssec/keys/42"

        body = %{
          message: "OK",
          data: %{
            id: 42,
            domain: "example.com",
            keytag: 12345,
            algorithm: 13,
            status: "PUBLISHED",
            published_at: "2025-01-01T01:00:00Z"
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, key} = DNSSEC.get_key(client, "example.com", 42)

      assert key.id == 42
      assert key.keytag == 12345
      assert key.published_at == "2025-01-01T01:00:00Z"
    end
  end

  describe "unpublish_key/3" do
    test "unpublishes a DNSSEC key" do
      plug = fn conn ->
        assert conn.method == "DELETE"
        assert conn.request_path == "/dns/v4/zones/example.com/dnssec/keys/42"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Key unpublished."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = DNSSEC.unpublish_key(client, "example.com", 42)
      assert result.message == "Key unpublished."
    end
  end

  describe "list_keys/2 edge cases" do
    test "lists keys with multiple filters" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["domain"] == "example.com"
        assert conn.query_params["algorithm"] == "13"
        assert conn.query_params["limit"] == "50"

        body = %{
          message: "OK",
          data: %{total: 0, limit: 50, offset: 0, results: []}
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, page} = DNSSEC.list_keys(client, domain: "example.com", algorithm: "13", limit: "50")

      assert page.total == 0
      assert page.results == []
    end

    test "lists keys without any filters" do
      plug = fn conn ->
        body = %{
          message: "OK",
          data: %{
            total: 2,
            limit: 100,
            offset: 0,
            results: [
              %{id: 1, domain: "a.com", status: "PUBLISHED", algorithm: 13},
              %{id: 2, domain: "b.com", status: "PUBLISHED", algorithm: 8}
            ]
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, page} = DNSSEC.list_keys(client)

      assert page.total == 2
      assert length(page.results) == 2
    end
  end

  describe "list_zone_keys/3 edge cases" do
    test "returns empty list when zone has no keys" do
      plug = fn conn ->
        body = %{message: "OK", data: []}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, keys} = DNSSEC.list_zone_keys(client, "example.com")
      assert keys == []
    end
  end

  describe "publish_key/3 edge cases" do
    test "publishes key with security_checks parameter" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["public_key"] == "AwEAAb..."
        assert conn.query_params["algorithm"] == "8"
        assert conn.query_params["digest_type"] == "2"
        assert conn.query_params["security_checks"] == "true"

        body = %{
          message: "Created",
          data: %{
            id: 99,
            domain: "secure.com",
            algorithm: 8,
            digest_type: 2,
            status: "PENDING_PUBLISH"
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(body))
      end

      client = client_with_plug(plug)

      {:ok, key} =
        DNSSEC.publish_key(client, "secure.com", %{
          public_key: "AwEAAb...",
          algorithm: "8",
          digest_type: "2",
          security_checks: "true"
        })

      assert key.id == 99
      assert key.algorithm == 8
    end

    test "publish_key returns error for invalid parameters" do
      plug = fn conn ->
        body = %{
          message: "Invalid parameters",
          errors: [%{code: "INVALID_ALGORITHM", message: "Unsupported algorithm"}]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(400, Jason.encode!(body))
      end

      client = client_with_plug(plug)

      {:error, error} =
        DNSSEC.publish_key(client, "example.com", %{
          public_key: "bad",
          algorithm: 999,
          digest_type: 999
        })

      assert error.status == 400
      assert length(error.errors) == 1
    end
  end

  describe "get_key/3 edge cases" do
    test "returns error for nonexistent key" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Key not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = DNSSEC.get_key(client, "example.com", 99999)
      assert error.status == 404
    end

    test "gets key with all fields populated" do
      plug = fn conn ->
        body = %{
          message: "OK",
          data: %{
            id: 42,
            domain: "example.com",
            keytag: 12345,
            flags: 257,
            algorithm: 13,
            digest: "ABCDEF",
            digest_type: 2,
            public_key: "AwEAAb...",
            status: "PUBLISHED",
            created_at: "2025-01-01T00:00:00Z",
            published_at: "2025-01-01T01:00:00Z",
            deleted_at: nil,
            unpublished_at: nil
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, key} = DNSSEC.get_key(client, "example.com", 42)

      assert key.flags == 257
      assert key.digest == "ABCDEF"
      assert key.public_key == "AwEAAb..."
      assert key.created_at == "2025-01-01T00:00:00Z"
      assert key.deleted_at == nil
    end
  end

  describe "unpublish_key/3 error handling" do
    test "returns error for nonexistent key" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Key not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = DNSSEC.unpublish_key(client, "example.com", 99999)
      assert error.status == 404
    end
  end

  describe "unsecure/2 error handling" do
    test "returns error when zone not secured" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(409, Jason.encode!(%{message: "DNSSEC is not enabled"}))
      end

      client = client_with_plug(plug)
      {:error, error} = DNSSEC.unsecure(client, "example.com")
      assert error.status == 409
    end
  end

  describe "error handling" do
    test "returns error for conflict" do
      plug = fn conn ->
        body = %{message: "DNSSEC already enabled"}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(409, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:error, error} = DNSSEC.secure(client, "example.com")

      assert error.status == 409
      assert error.message == "DNSSEC already enabled"
    end

    test "returns error for 401 unauthorized" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(401, Jason.encode!(%{message: "This token is invalid"}))
      end

      client = client_with_plug(plug)
      {:error, error} = DNSSEC.list_keys(client)

      assert error.status == 401
      assert error.message == "This token is invalid"
    end

    test "returns error for 500 internal server error" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(500, Jason.encode!(%{message: "Internal server error"}))
      end

      client = client_with_plug(plug)
      {:error, error} = DNSSEC.unsecure(client, "example.com")

      assert error.status == 500
    end

    test "returns error for 404 key not found" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Key not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = DNSSEC.get_key(client, "example.com", 999)

      assert error.status == 404
      assert error.message == "Key not found"
    end
  end
end
