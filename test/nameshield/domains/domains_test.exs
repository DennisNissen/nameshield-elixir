defmodule Nameshield.DomainsTest do
  use ExUnit.Case, async: true

  alias Nameshield.Client
  alias Nameshield.Domains

  defp client_with_plug(plug) do
    Client.new(token: "test-token", req_options: [plug: plug])
  end

  describe "search/2" do
    test "sends GET with query params and parses domain list" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/registrar/v2/domains"

        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["domain_searched"] == "example"

        body = %{
          message: "Ok",
          data: [
            %{domain: "example.com", status: "CREATED", bastion: false},
            %{domain: "example.fr", status: "CREATED", bastion: true}
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, domains} = Domains.search(client, domain_searched: "example")

      assert length(domains) == 2
      assert hd(domains).domain == "example.com"
      assert hd(domains).status == "CREATED"
    end
  end

  describe "create/2" do
    test "sends POST with domain params including nameservers" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/registrar/v2/domains"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)

        assert decoded["domain"] == "example.com"
        assert decoded["period"] == 1
        assert decoded["owner"] == "NSINT-1234"
        assert length(decoded["nameservers"]) == 2

        [ns1, _ns2] = decoded["nameservers"]
        assert ns1["name"] == "ns1.example.com"
        assert ns1["primary"] == true

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Domain name created."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Domains.create(client, %{
          domain: "example.com",
          period: 1,
          owner: "NSINT-1234",
          nameservers: [
            %{name: "ns1.example.com", primary: true},
            %{name: "ns2.example.com"}
          ]
        })

      assert result.message == "Domain name created."
    end
  end

  describe "get/2" do
    test "retrieves domain info and parses to struct" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/registrar/v2/domains/example.com"

        body = %{
          message: "Ok",
          data: %{
            domain: "example.com",
            unicode: "example.com",
            expirationDate: "2025-12-31",
            status: "CREATED",
            owner: "NSINT-1234",
            admin: "NSINT-1234",
            tech: "NSINT-5678",
            authInfo: "AUTH123",
            nameservers: [
              %{name: "ns1.example.com", primary: true, hidden: false, synchronized: false},
              %{name: "ns2.example.com", primary: false, hidden: false, synchronized: true}
            ],
            bastion: false
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, domain} = Domains.get(client, "example.com")

      assert domain.domain == "example.com"
      assert domain.expiration_date == "2025-12-31"
      assert domain.auth_info == "AUTH123"
      assert length(domain.nameservers) == 2

      [ns1, ns2] = domain.nameservers
      assert ns1.name == "ns1.example.com"
      assert ns1.primary == true
      assert ns2.synchronized == true
    end
  end

  describe "update/3" do
    test "sends PUT with update params" do
      plug = fn conn ->
        assert conn.method == "PUT"
        assert conn.request_path == "/registrar/v2/domains/example.com"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["tech"] == "NSINT-9999"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Domain updated."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Domains.update(client, "example.com", %{tech: "NSINT-9999"})
      assert result.message == "Domain updated."
    end
  end

  describe "delete/3" do
    test "sends DELETE without body" do
      plug = fn conn ->
        assert conn.method == "DELETE"
        assert conn.request_path == "/registrar/v2/domains/example.com"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Domain deleted."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Domains.delete(client, "example.com")
      assert result.message == "Domain deleted."
    end

    test "sends DELETE with abandon options" do
      plug = fn conn ->
        assert conn.method == "DELETE"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["abandonType"] == "ATDATE"
        assert decoded["abandonDate"] == "2025-06-01"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Domain scheduled for deletion."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Domains.delete(client, "example.com", %{
          abandon_type: "ATDATE",
          abandon_date: "2025-06-01"
        })

      assert result.message == "Domain scheduled for deletion."
    end
  end

  describe "transfer/2" do
    test "sends POST to transfer endpoint" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/registrar/v2/domains/transfer"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["domain"] == "example.com"
        assert decoded["authInfo"] == "AUTH-CODE"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Domain name in pending transfer."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Domains.transfer(client, %{domain: "example.com", auth_info: "AUTH-CODE"})

      assert result.message == "Domain name in pending transfer."
    end
  end

  describe "renew/3" do
    test "sends POST to renew endpoint" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/registrar/v2/domains/example.com/renew"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["expiryDate"] == "2025-12-31"
        assert decoded["period"] == 1

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Domain renewed."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Domains.renew(client, "example.com", %{expiry_date: "2025-12-31", period: 1})
      assert result.message == "Domain renewed."
    end
  end

  describe "restore/2" do
    test "sends POST to restore endpoint" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/registrar/v2/domains/example.com/restore"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Domain restored."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Domains.restore(client, "example.com")
      assert result.message == "Domain restored."
    end
  end

  describe "search/2 edge cases" do
    test "search without any options" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/registrar/v2/domains"

        body = %{message: "Ok", data: []}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, domains} = Domains.search(client)
      assert domains == []
    end

    test "search with multiple filter params" do
      plug = fn conn ->
        conn = Plug.Conn.fetch_query_params(conn)
        assert conn.query_params["domain_searched"] == "test"
        assert conn.query_params["status"] == "CREATED"
        assert conn.query_params["with_bastion"] == "true"

        body = %{
          message: "Ok",
          data: [%{domain: "test.com", status: "CREATED", bastion: true}]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)

      {:ok, domains} =
        Domains.search(client, domain_searched: "test", status: "CREATED", with_bastion: "true")

      assert length(domains) == 1
      assert hd(domains).bastion == true
    end

    test "search returns error on server error" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(500, Jason.encode!(%{message: "Internal Server Error"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Domains.search(client, domain_searched: "test")
      assert error.status == 500
    end
  end

  describe "create/2 edge cases" do
    test "creates domain with Nameserver structs" do
      alias Nameshield.Domains.Schemas.Nameserver

      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)

        [ns1, ns2] = decoded["nameservers"]
        assert ns1["name"] == "ns1.example.com"
        assert ns1["primary"] == true
        refute Map.has_key?(ns1, "hidden")
        assert ns2["name"] == "ns2.example.com"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Domain name created."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Domains.create(client, %{
          domain: "example.com",
          period: 1,
          owner: "NSINT-1234",
          nameservers: [
            %Nameserver{name: "ns1.example.com", primary: true},
            %Nameserver{name: "ns2.example.com"}
          ]
        })

      assert result.message == "Domain name created."
    end

    test "creates domain with all optional params" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)

        assert decoded["domain"] == "example.fr"
        assert decoded["commandDate"] == "2025-06-01"
        assert decoded["period"] == 2
        assert decoded["owner"] == "NSINT-1234"
        assert decoded["admin"] == "NSINT-1234"
        assert decoded["tech"] == "NSINT-5678"
        assert decoded["authInfo"] == "AUTH-CODE"
        assert decoded["language"] == "fr"
        assert decoded["tmNoticeXml"] == "<notice>...</notice>"
        assert decoded["tmNoticeDate"] == "2025-01-01"
        assert decoded["addons"] == %{"fr" => %{"publier" => "1"}}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Domain name created."}))
      end

      client = client_with_plug(plug)

      {:ok, _} =
        Domains.create(client, %{
          domain: "example.fr",
          command_date: "2025-06-01",
          period: 2,
          owner: "NSINT-1234",
          admin: "NSINT-1234",
          tech: "NSINT-5678",
          auth_info: "AUTH-CODE",
          language: "fr",
          tm_notice_xml: "<notice>...</notice>",
          tm_notice_date: "2025-01-01",
          nameservers: [%{name: "ns1.example.fr", primary: true}],
          addons: %{"fr" => %{"publier" => "1"}}
        })
    end

    test "create returns error for validation failure" do
      plug = fn conn ->
        body = %{
          message: "Validation failed",
          errors: [%{code: "DOMAIN_INVALID", message: "Domain format invalid"}]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(400, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:error, error} = Domains.create(client, %{domain: "invalid"})
      assert error.status == 400
      assert length(error.errors) == 1
    end
  end

  describe "get/2 error handling" do
    test "returns error when domain not found" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Domain not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Domains.get(client, "nonexistent.com")
      assert error.status == 404
      assert error.message == "Domain not found"
    end
  end

  describe "update/3 edge cases" do
    test "updates domain with multiple fields including nameservers" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["admin"] == "NSINT-9999"
        assert decoded["tech"] == "NSINT-8888"
        assert length(decoded["nameservers"]) == 2

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Domain updated."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Domains.update(client, "example.com", %{
          admin: "NSINT-9999",
          tech: "NSINT-8888",
          nameservers: [
            %{name: "ns1.new.com", primary: true},
            %{name: "ns2.new.com"}
          ]
        })

      assert result.message == "Domain updated."
    end
  end

  describe "delete/3 edge cases" do
    test "sends DELETE with abandon_type NOW" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["abandonType"] == "NOW"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Domain deleted immediately."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Domains.delete(client, "example.com", %{abandon_type: "NOW"})
      assert result.message == "Domain deleted immediately."
    end

    test "sends DELETE with abandon_type CANCEL" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["abandonType"] == "CANCEL"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Deletion cancelled."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Domains.delete(client, "example.com", %{abandon_type: "CANCEL"})
      assert result.message == "Deletion cancelled."
    end
  end

  describe "transfer/2 edge cases" do
    test "transfer with all params" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["domain"] == "transfer.com"
        assert decoded["authInfo"] == "AUTH-XYZ"
        assert decoded["owner"] == "NSINT-1234"
        assert decoded["period"] == 1

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Domain name in pending transfer."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Domains.transfer(client, %{
          domain: "transfer.com",
          auth_info: "AUTH-XYZ",
          owner: "NSINT-1234",
          period: 1
        })

      assert result.message == "Domain name in pending transfer."
    end

    test "transfer returns error for unauthorized" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(401, Jason.encode!(%{message: "Unauthorized"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Domains.transfer(client, %{domain: "test.com", auth_info: "WRONG"})
      assert error.status == 401
    end
  end

  describe "check/2" do
    test "checks availability and parses DomainCheck struct" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/registrar/v2/domains/example.com/check"

        body = %{
          message: "Ok",
          data: %{
            available: true,
            premium: false,
            dpmlExists: false,
            trademarkExists: false,
            reserved: false,
            collision: false
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, check} = Domains.check(client, "example.com")

      assert check.available == true
      assert check.premium == false
      assert check.dpml_exists == false
    end

    test "checks unavailable domain with all flags" do
      plug = fn conn ->
        body = %{
          message: "Ok",
          data: %{
            available: false,
            premium: true,
            dpmlExists: true,
            trademarkExists: true,
            reserved: true,
            collision: true,
            launchDate: "2025-06-01"
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, check} = Domains.check(client, "premium-domain.com")

      assert check.available == false
      assert check.premium == true
      assert check.dpml_exists == true
      assert check.trademark_exists == true
      assert check.reserved == true
      assert check.collision == true
      assert check.launch_date == "2025-06-01"
    end
  end
end
