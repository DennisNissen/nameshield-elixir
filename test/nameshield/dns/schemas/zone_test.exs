defmodule Nameshield.DNS.Schemas.ZoneTest do
  use ExUnit.Case, async: true

  alias Nameshield.DNS.Schemas.Zone

  describe "from_json/1" do
    test "parses full zone response" do
      json = %{
        "id" => 1,
        "customer_id" => 42,
        "name" => "example.com",
        "parent_zone" => nil,
        "status" => "ACTIVE",
        "dnssec_status" => "SECURED",
        "strategic" => true,
        "dns_hosting_only" => false,
        "managed_primary_dns" => true,
        "nameservers" => [
          %{"name" => "ns1.example.com", "primary" => true, "hidden" => false, "synchronized" => false}
        ]
      }

      zone = Zone.from_json(json)

      assert zone.id == 1
      assert zone.customer_id == 42
      assert zone.name == "example.com"
      assert zone.parent_zone == nil
      assert zone.status == "ACTIVE"
      assert zone.dnssec_status == "SECURED"
      assert zone.strategic == true
      assert zone.dns_hosting_only == false
      assert zone.managed_primary_dns == true
      assert length(zone.nameservers) == 1
      assert hd(zone.nameservers).name == "ns1.example.com"
      assert hd(zone.nameservers).primary == true
    end

    test "handles minimal zone" do
      json = %{"name" => "minimal.com", "status" => "ACTIVE"}

      zone = Zone.from_json(json)

      assert zone.name == "minimal.com"
      assert zone.status == "ACTIVE"
      assert zone.id == nil
      assert zone.nameservers == nil
    end

    test "handles empty nameservers list" do
      json = %{"name" => "test.com", "nameservers" => []}

      zone = Zone.from_json(json)
      assert zone.nameservers == []
    end

    test "handles null nameservers" do
      json = %{"name" => "test.com", "nameservers" => nil}

      zone = Zone.from_json(json)
      assert zone.nameservers == nil
    end

    test "parses zone with parent_zone" do
      json = %{
        "name" => "sub.example.com",
        "parent_zone" => "example.com",
        "status" => "ACTIVE"
      }

      zone = Zone.from_json(json)
      assert zone.parent_zone == "example.com"
    end

    test "parses zone with multiple nameservers" do
      json = %{
        "name" => "multi.com",
        "nameservers" => [
          %{"name" => "ns1.multi.com", "primary" => true, "hidden" => false, "synchronized" => false},
          %{"name" => "ns2.multi.com", "primary" => false, "hidden" => true, "synchronized" => true},
          %{"name" => "ns3.multi.com", "primary" => false, "hidden" => false, "synchronized" => true}
        ]
      }

      zone = Zone.from_json(json)
      assert length(zone.nameservers) == 3

      [ns1, ns2, ns3] = zone.nameservers
      assert ns1.primary == true
      assert ns2.hidden == true
      assert ns3.synchronized == true
    end

    test "parses WAITING_VALIDATION status" do
      json = %{"name" => "pending.com", "status" => "WAITING_VALIDATION"}

      zone = Zone.from_json(json)
      assert zone.status == "WAITING_VALIDATION"
    end

    test "parses all dnssec statuses" do
      for status <- ["UNSECURED", "SECURING", "SECURED", "UNSECURING"] do
        json = %{"name" => "test.com", "dnssec_status" => status}
        zone = Zone.from_json(json)
        assert zone.dnssec_status == status
      end
    end
  end
end
