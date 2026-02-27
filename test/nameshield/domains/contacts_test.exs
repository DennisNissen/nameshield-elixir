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

  describe "create/2 edge cases" do
    test "creates corporate contact with all fields" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)

        assert decoded["organization"] == "Big Corp"
        assert decoded["juridic"] == "m"
        assert decoded["type"] == "owner"
        assert decoded["extension"] == "com"
        assert decoded["phone"] == "+33 123456789"
        assert decoded["fax"] == "+33 987654321"
        assert decoded["customerId"] == 42
        assert decoded["state"] == "Ile-de-France"
        assert decoded["addons"] == %{"fr" => %{"publier" => "1"}}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Ok", data: %{handle: "NSINT-CORP"}}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Contacts.create(client, %{
          extension: "com",
          type: "owner",
          juridic: "m",
          organization: "Big Corp",
          address: "1 Main St",
          postal_code: "75001",
          city: "Paris",
          state: "Ile-de-France",
          country: "FR",
          email: "admin@bigcorp.com",
          phone: "+33 123456789",
          fax: "+33 987654321",
          customer_id: 42,
          addons: %{"fr" => %{"publier" => "1"}}
        })

      assert result["handle"] == "NSINT-CORP"
    end

    test "create returns error for validation failure" do
      plug = fn conn ->
        body = %{
          message: "Validation failed",
          errors: [%{code: "EMAIL_INVALID", message: "Invalid email format"}]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(400, Jason.encode!(body))
      end

      client = client_with_plug(plug)

      {:error, error} =
        Contacts.create(client, %{
          extension: "fr",
          type: "owner",
          email: "not-an-email"
        })

      assert error.status == 400
      assert length(error.errors) == 1
    end
  end

  describe "get/2 edge cases" do
    test "retrieves single contact (non-list data)" do
      plug = fn conn ->
        assert conn.request_path == "/registrar/v1/contacts/NSINT-SINGLE"

        body = %{
          message: "Ok",
          data: %{
            lastName: "Solo",
            firstName: "Han",
            address: "1 Galaxy Way",
            postalCode: "00001",
            city: "Coruscant",
            country: "US",
            email: "han@falcon.com",
            type: "tech",
            handle: "NSINT-SINGLE"
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, contact} = Contacts.get(client, "NSINT-SINGLE")

      assert %Nameshield.Domains.Schemas.Contact{} = contact
      assert contact.last_name == "Solo"
      assert contact.handle == "NSINT-SINGLE"
    end

    test "get returns error for nonexistent handle" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Contact not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Contacts.get(client, "NSINT-NONEXISTENT")
      assert error.status == 404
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

    test "updates multiple fields at once" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)

        assert decoded["email"] == "updated@company.com"
        assert decoded["phone"] == "+33 111222333"
        assert decoded["address"] == "99 New Street"
        assert map_size(decoded) == 3

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Contact updated."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Contacts.update(client, "NSINT-1234", %{
          email: "updated@company.com",
          phone: "+33 111222333",
          address: "99 New Street"
        })

      assert result.message == "Contact updated."
    end

    test "update returns error for nonexistent contact" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Contact not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Contacts.update(client, "NSINT-GONE", %{email: "x@y.com"})
      assert error.status == 404
    end
  end
end
