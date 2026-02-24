defmodule Nameshield.Domains.Schemas.ContactTest do
  use ExUnit.Case, async: true

  alias Nameshield.Domains.Schemas.Contact

  describe "from_json/1" do
    test "parses full contact response" do
      json = %{
        "lastName" => "Doe",
        "firstName" => "John",
        "organization" => "Company Corp",
        "address" => "12 rue du champ",
        "postalCode" => "49000",
        "city" => "Angers",
        "state" => "Maine et Loire",
        "country" => "France",
        "phone" => "+33 123456789",
        "fax" => "+33 987456321",
        "email" => "j.doe@company.com",
        "customerId" => 0,
        "juridic" => "p",
        "type" => "owner",
        "handle" => "NSINT-1234",
        "modifId" => 1_325_454,
        "modifInProgress" => true,
        "addons" => %{"fr" => %{"publier" => "1"}}
      }

      contact = Contact.from_json(json)

      assert contact.last_name == "Doe"
      assert contact.first_name == "John"
      assert contact.organization == "Company Corp"
      assert contact.address == "12 rue du champ"
      assert contact.postal_code == "49000"
      assert contact.city == "Angers"
      assert contact.state == "Maine et Loire"
      assert contact.country == "France"
      assert contact.phone == "+33 123456789"
      assert contact.fax == "+33 987456321"
      assert contact.email == "j.doe@company.com"
      assert contact.customer_id == 0
      assert contact.juridic == "p"
      assert contact.type == "owner"
      assert contact.handle == "NSINT-1234"
      assert contact.modif_id == 1_325_454
      assert contact.modif_in_progress == true
      assert contact.addons == %{"fr" => %{"publier" => "1"}}
    end

    test "handles corporate contact without personal name fields" do
      json = %{
        "organization" => "Big Corp",
        "address" => "1 Main St",
        "postalCode" => "75001",
        "city" => "Paris",
        "country" => "FR",
        "email" => "admin@bigcorp.com",
        "juridic" => "m",
        "type" => "owner",
        "handle" => "NSINT-5678"
      }

      contact = Contact.from_json(json)

      assert contact.organization == "Big Corp"
      assert contact.last_name == nil
      assert contact.first_name == nil
      assert contact.fax == nil
      assert contact.modif_id == nil
      assert contact.modif_in_progress == nil
    end
  end
end
