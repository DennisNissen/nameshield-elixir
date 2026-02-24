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
  end
end
