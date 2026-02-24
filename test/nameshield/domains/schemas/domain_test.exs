defmodule Nameshield.Domains.Schemas.DomainTest do
  use ExUnit.Case, async: true

  alias Nameshield.Domains.Schemas.Domain

  describe "from_json/1" do
    test "parses full domain response" do
      json = %{
        "domain" => "example.com",
        "unicode" => "example.com",
        "customerId" => 42,
        "commandDate" => "2025-01-01",
        "nicCreationDate" => "2020-01-01",
        "creationDate" => "2020-01-15",
        "abandonDate" => nil,
        "expirationDate" => "2025-12-31",
        "expirationDateToRenew" => "2025-12-31",
        "action" => "CREATE",
        "activeModif" => false,
        "status" => "CREATED",
        "statusList" => ["clientTransferProhibited"],
        "authInfo" => "AUTH123",
        "owner" => "NSINT-1234",
        "admin" => "NSINT-1234",
        "tech" => "NSINT-5678",
        "bastion" => true,
        "nameservers" => [
          %{"name" => "ns1.example.com", "primary" => true, "hidden" => false, "synchronized" => false}
        ],
        "addons" => %{"fr" => %{"publier" => "1"}}
      }

      domain = Domain.from_json(json)

      assert domain.domain == "example.com"
      assert domain.unicode == "example.com"
      assert domain.customer_id == 42
      assert domain.command_date == "2025-01-01"
      assert domain.nic_creation_date == "2020-01-01"
      assert domain.creation_date == "2020-01-15"
      assert domain.abandon_date == nil
      assert domain.expiration_date == "2025-12-31"
      assert domain.expiration_date_to_renew == "2025-12-31"
      assert domain.action == "CREATE"
      assert domain.active_modif == false
      assert domain.status == "CREATED"
      assert domain.status_list == ["clientTransferProhibited"]
      assert domain.auth_info == "AUTH123"
      assert domain.owner == "NSINT-1234"
      assert domain.admin == "NSINT-1234"
      assert domain.tech == "NSINT-5678"
      assert domain.bastion == true
      assert domain.addons == %{"fr" => %{"publier" => "1"}}

      assert length(domain.nameservers) == 1
      [ns] = domain.nameservers
      assert ns.name == "ns1.example.com"
      assert ns.primary == true
    end

    test "handles minimal domain with missing fields" do
      json = %{"domain" => "minimal.com", "status" => "ORDERED"}

      domain = Domain.from_json(json)

      assert domain.domain == "minimal.com"
      assert domain.status == "ORDERED"
      assert domain.unicode == nil
      assert domain.customer_id == nil
      assert domain.nameservers == nil
      assert domain.auth_info == nil
      assert domain.owner == nil
      assert domain.addons == nil
    end

    test "handles empty nameservers list" do
      json = %{"domain" => "test.com", "nameservers" => []}

      domain = Domain.from_json(json)
      assert domain.nameservers == []
    end

    test "handles nameservers being nil" do
      json = %{"domain" => "test.com", "nameservers" => nil}

      domain = Domain.from_json(json)
      assert domain.nameservers == nil
    end
  end
end
