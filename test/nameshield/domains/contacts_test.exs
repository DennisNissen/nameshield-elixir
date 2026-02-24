defmodule Nameshield.Domains.ContactsTest do
  use ExUnit.Case, async: true

  alias Nameshield.Client
  alias Nameshield.Domains.Contacts

  defp client_with_plug(plug) do
    Client.new(token: "test-token", req_options: [plug: plug])
  end

  describe "create/2" do
    test "sends POST with camelCase keys" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/registrar/v1/contacts"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)

        assert decoded["lastName"] == "Doe"
        assert decoded["firstName"] == "John"
        assert decoded["postalCode"] == "49000"
        assert decoded["extension"] == "fr"
        assert decoded["type"] == "owner"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Ok", data: %{handle: "NSINT-1234"}}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Contacts.create(client, %{
          extension: "fr",
          type: "owner",
          last_name: "Doe",
          first_name: "John",
          address: "12 rue du champ",
          postal_code: "49000",
          city: "Angers",
          country: "FR",
          email: "j.doe@company.com"
        })

      assert result["handle"] == "NSINT-1234"
    end
  end

  describe "get/2" do
    test "retrieves contact by handle and parses to struct" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/registrar/v1/contacts/NSINT-1234"

        body = %{
          message: "Ok",
          data: [
            %{
              lastName: "Doe",
              firstName: "John",
              organization: "Company corp",
              address: "12 rue du champ",
              postalCode: "49000",
              city: "Angers",
              state: "Maine et Loire",
              country: "France",
              phone: "+33 123456789",
              email: "j.doe@company.com",
              customerId: 0,
              juridic: "p",
              type: "owner",
              handle: "NSINT-1234",
              modifId: 1_325_454,
              modifInProgress: true
            }
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, [contact]} = Contacts.get(client, "NSINT-1234")

      assert contact.last_name == "Doe"
      assert contact.first_name == "John"
      assert contact.handle == "NSINT-1234"
      assert contact.postal_code == "49000"
      assert contact.modif_in_progress == true
    end
  end

  describe "update/3" do
    test "sends PUT with only changed fields" do
      plug = fn conn ->
        assert conn.method == "PUT"
        assert conn.request_path == "/registrar/v1/contacts/NSINT-1234"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)

        assert decoded["email"] == "new@company.com"
        assert map_size(decoded) == 1

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Contact updated."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Contacts.update(client, "NSINT-1234", %{email: "new@company.com"})
      assert result.message == "Contact updated."
    end
  end
end
