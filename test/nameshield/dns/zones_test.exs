defmodule Nameshield.DNS.ZonesTest do
  use ExUnit.Case, async: true

  alias Nameshield.Client
  alias Nameshield.DNS.Zones

  defp client_with_plug(plug) do
    Client.new(token: "test-token", req_options: [plug: plug])
  end

  describe "list/2" do
    test "lists zones with query params" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/dns/v4/zones"

        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["name"] == "example.com"
        assert conn.query_params["status"] == "ACTIVE"

        body = %{
          message: "OK",
          data: [
            %{id: 1, name: "example.com", status: "ACTIVE", dnssec_status: "UNSECURED"},
            %{id: 2, name: "example.org", status: "ACTIVE", dnssec_status: "SECURED"}
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, zones} = Zones.list(client, name: "example.com", status: "ACTIVE")

      assert length(zones) == 2
      assert hd(zones).name == "example.com"
      assert hd(zones).status == "ACTIVE"
    end

    test "lists zones with default (empty) opts" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params == %{}

        body = %{message: "OK", data: []}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, zones} = Zones.list(client)

      assert zones == []
    end
  end

  describe "create/2" do
    test "creates a zone with nameservers" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/dns/v4/zones"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["name"] == "example.com"
        assert length(decoded["nameservers"]) == 2
        assert hd(decoded["nameservers"])["primary"] == true

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(%{message: "Created"}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Zones.create(client, %{
          name: "example.com",
          nameservers: [
            %{name: "ns1.example.com", primary: true},
            %{name: "ns2.example.com"}
          ]
        })

      assert result.message == "Created"
    end

    test "creates a zone with name only (minimal params)" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["name"] == "minimal.com"
        refute Map.has_key?(decoded, "nameservers")

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(%{message: "Created"}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Zones.create(client, %{name: "minimal.com"})
      assert result.message == "Created"
    end

    test "creates a zone with Nameserver structs" do
      alias Nameshield.Domains.Schemas.Nameserver

      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert length(decoded["nameservers"]) == 1
        assert hd(decoded["nameservers"])["name"] == "ns1.example.com"
        assert hd(decoded["nameservers"])["primary"] == true

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(%{message: "Created"}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Zones.create(client, %{
          name: "example.com",
          nameservers: [%Nameserver{name: "ns1.example.com", primary: true}]
        })

      assert result.message == "Created"
    end
  end

  describe "get/3" do
    test "exports a single zone" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/dns/v4/zones/example.com"

        body = %{
          message: "OK",
          data: %{
            id: 1,
            name: "example.com",
            status: "ACTIVE",
            dnssec_status: "UNSECURED",
            nameservers: [
              %{name: "ns1.example.com", primary: true, hidden: false, synchronized: false}
            ]
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, zone} = Zones.get(client, "example.com")

      assert zone.name == "example.com"
      assert zone.status == "ACTIVE"
      assert length(zone.nameservers) == 1
    end

    test "passes show_updates query param" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["show_updates"] == "true"

        body = %{message: "OK", data: %{name: "example.com", status: "ACTIVE"}}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, _zone} = Zones.get(client, "example.com", show_updates: "true")
    end
  end

  describe "update/3" do
    test "updates zone nameservers" do
      plug = fn conn ->
        assert conn.method == "PUT"
        assert conn.request_path == "/dns/v4/zones/example.com"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert length(decoded["nameservers"]) == 1

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Zone updated."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Zones.update(client, "example.com", %{
          nameservers: [%{name: "ns1.new.com", primary: true}]
        })

      assert result.message == "Zone updated."
    end
  end

  describe "delete/2" do
    test "deletes a zone" do
      plug = fn conn ->
        assert conn.method == "DELETE"
        assert conn.request_path == "/dns/v4/zones/example.com"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Zone deleted."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Zones.delete(client, "example.com")
      assert result.message == "Zone deleted."
    end
  end

  describe "update_soa/3" do
    test "updates SOA record" do
      plug = fn conn ->
        assert conn.method == "PUT"
        assert conn.request_path == "/dns/v4/zones/example.com/soa"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["ttl"] == 3600
        assert decoded["soa"]["email"] == "admin@example.com"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "SOA updated."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Zones.update_soa(client, "example.com", %{
          ttl: 3600,
          soa: %{email: "admin@example.com"}
        })

      assert result.message == "SOA updated."
    end
  end

  describe "import/4" do
    test "imports zone content" do
      plug = fn conn ->
        assert conn.method == "PUT"
        assert conn.request_path == "/dns/v4/zones/example.com/import"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert length(decoded["records"]) == 1

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Zone imported."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Zones.import(client, "example.com", %{
          ttl: 3600,
          records: [%{name: "www", type: "A", data: "192.0.2.1"}]
        })

      assert result.message == "Zone imported."
    end

    test "passes update_comment_and_tags query param" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["update_comment_and_tags"] == "true"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "OK"}))
      end

      client = client_with_plug(plug)

      {:ok, _} =
        Zones.import(client, "example.com", %{records: []},
          update_comment_and_tags: "true"
        )
    end
  end

  describe "export/2" do
    test "exports multiple zones" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/dns/v4/zones/export"

        body = %{
          message: "OK",
          data: [
            %{name: "example.com", status: "ACTIVE"},
            %{name: "example.org", status: "ACTIVE"}
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, zones} = Zones.export(client)

      assert length(zones) == 2
    end

    test "passes zonename and show_updates query params" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["zonename"] == "example.com,example.org"
        assert conn.query_params["show_updates"] == "true"

        body = %{message: "OK", data: [%{name: "example.com"}]}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)

      {:ok, zones} =
        Zones.export(client, zonename: "example.com,example.org", show_updates: "true")

      assert length(zones) == 1
    end
  end

  describe "validate/3" do
    test "validates zone modifications" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/dns/v4/zones/example.com/validate"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Zone validated."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Zones.validate(client, "example.com")
      assert result.message == "Zone validated."
    end

    test "passes include_other_users_changes query param" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["include_other_users_changes"] == "true"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "OK"}))
      end

      client = client_with_plug(plug)
      {:ok, _} = Zones.validate(client, "example.com", include_other_users_changes: "true")
    end
  end

  describe "cancel/3" do
    test "cancels zone modifications" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/dns/v4/zones/example.com/cancel"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Changes cancelled."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Zones.cancel(client, "example.com")
      assert result.message == "Changes cancelled."
    end

    test "passes include_other_users_changes query param" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["include_other_users_changes"] == "true"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "OK"}))
      end

      client = client_with_plug(plug)
      {:ok, _} = Zones.cancel(client, "example.com", include_other_users_changes: "true")
    end
  end

  describe "list/2 edge cases" do
    test "lists zones without any filters" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/dns/v4/zones"

        body = %{message: "OK", data: [%{name: "zone1.com", status: "ACTIVE"}]}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, zones} = Zones.list(client)
      assert length(zones) == 1
    end

    test "lists zones with pagination params" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["limit"] == "10"
        assert conn.query_params["offset"] == "20"
        assert conn.query_params["sort"] == "name"

        body = %{message: "OK", data: []}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, zones} = Zones.list(client, limit: "10", offset: "20", sort: "name")
      assert zones == []
    end

    test "lists zones filtered by dnssec_status" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["dnssec_status"] == "SECURED"

        body = %{
          message: "OK",
          data: [%{name: "secure.com", status: "ACTIVE", dnssec_status: "SECURED"}]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, zones} = Zones.list(client, dnssec_status: "SECURED")
      assert hd(zones).dnssec_status == "SECURED"
    end
  end

  describe "create/2 edge cases" do
    test "creates zone with Nameserver structs" do
      alias Nameshield.Domains.Schemas.Nameserver

      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["name"] == "new.com"
        [ns] = decoded["nameservers"]
        assert ns["name"] == "ns1.new.com"
        assert ns["primary"] == true

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(%{message: "Created"}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Zones.create(client, %{
          name: "new.com",
          nameservers: [%Nameserver{name: "ns1.new.com", primary: true}]
        })

      assert result.message == "Created"
    end

    test "creates zone with customer_id" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["name"] == "customer.com"
        assert decoded["customer_id"] == 42

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(201, Jason.encode!(%{message: "Created"}))
      end

      client = client_with_plug(plug)
      {:ok, _} = Zones.create(client, %{name: "customer.com", customer_id: 42})
    end

    test "create returns error for duplicate zone" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(409, Jason.encode!(%{message: "Zone already exists"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Zones.create(client, %{name: "existing.com"})
      assert error.status == 409
    end
  end

  describe "update_soa/3 edge cases" do
    test "updates SOA with all fields" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["ttl"] == 28800

        soa = decoded["soa"]
        assert soa["email"] == "hostmaster@example.com"
        assert soa["refresh"] == 28800
        assert soa["retry"] == 7200
        assert soa["expire"] == 604_800
        assert soa["minimum"] == 7200

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "SOA updated."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Zones.update_soa(client, "example.com", %{
          ttl: 28800,
          soa: %{
            email: "hostmaster@example.com",
            refresh: 28800,
            retry: 7200,
            expire: 604_800,
            minimum: 7200
          }
        })

      assert result.message == "SOA updated."
    end
  end

  describe "import/4 edge cases" do
    test "imports with clear_zone option" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["clear_zone"] == "true"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert length(decoded["records"]) == 2

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Zone imported."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Zones.import(
          client,
          "example.com",
          %{
            ttl: 3600,
            records: [
              %{name: "www", type: "A", data: "192.0.2.1"},
              %{name: "mail", type: "MX", data: "10 mail.example.com"}
            ]
          },
          clear_zone: "true"
        )

      assert result.message == "Zone imported."
    end

    test "imports with SOA settings" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["ttl"] == 7200
        assert decoded["soa"]["email"] == "admin@example.com"
        assert length(decoded["records"]) == 1

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Zone imported."}))
      end

      client = client_with_plug(plug)

      {:ok, _} =
        Zones.import(client, "example.com", %{
          ttl: 7200,
          soa: %{email: "admin@example.com"},
          records: [%{name: "@", type: "A", data: "192.0.2.1"}]
        })
    end
  end

  describe "export/2 edge cases" do
    test "exports zones with filters" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["zonename"] == "example.com,example.org"
        assert conn.query_params["show_zone_content"] == "true"

        body = %{
          message: "OK",
          data: [
            %{name: "example.com", status: "ACTIVE"},
            %{name: "example.org", status: "ACTIVE"}
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)

      {:ok, zones} =
        Zones.export(client,
          zonename: "example.com,example.org",
          show_zone_content: "true"
        )

      assert length(zones) == 2
    end

    test "exports empty list when no zones match" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "OK", data: []}))
      end

      client = client_with_plug(plug)
      {:ok, zones} = Zones.export(client)
      assert zones == []
    end
  end

  describe "cancel/3 edge cases" do
    test "cancel with include_other_users_changes" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["include_other_users_changes"] == "true"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "All changes cancelled."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Zones.cancel(client, "example.com", include_other_users_changes: "true")
      assert result.message == "All changes cancelled."
    end
  end

  describe "delete/2 error handling" do
    test "returns error when zone has pending changes" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(409, Jason.encode!(%{message: "Zone has pending changes"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Zones.delete(client, "example.com")
      assert error.status == 409
    end
  end

  describe "error handling" do
    test "returns error for 404" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Zone not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Zones.get(client, "nonexistent.com")

      assert error.status == 404
      assert error.message == "Zone not found"
    end

    test "returns error for 401 unauthorized" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(401, Jason.encode!(%{message: "This token is invalid"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Zones.list(client)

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
      {:error, error} = Zones.create(client, %{name: "example.com"})

      assert error.status == 500
      assert error.message == "Internal server error"
    end

    test "returns error with structured errors array" do
      plug = fn conn ->
        body = %{
          message: "Validation failed",
          errors: [
            %{code: "INVALID_INPUT", message: "Name is required"},
            %{code: "INVALID_INPUT", message: "Invalid nameserver"}
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(400, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:error, error} = Zones.create(client, %{})

      assert error.status == 400
      assert length(error.errors) == 2
    end
  end
end
