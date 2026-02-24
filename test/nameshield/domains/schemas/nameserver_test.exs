defmodule Nameshield.Domains.Schemas.NameserverTest do
  use ExUnit.Case, async: true

  alias Nameshield.Domains.Schemas.Nameserver

  describe "from_json/1" do
    test "parses full nameserver" do
      json = %{
        "name" => "ns1.example.com",
        "primary" => true,
        "hidden" => false,
        "synchronized" => false
      }

      ns = Nameserver.from_json(json)

      assert ns.name == "ns1.example.com"
      assert ns.primary == true
      assert ns.hidden == false
      assert ns.synchronized == false
    end

    test "handles nameserver with only name" do
      json = %{"name" => "ns2.example.com"}

      ns = Nameserver.from_json(json)

      assert ns.name == "ns2.example.com"
      assert ns.primary == nil
      assert ns.hidden == nil
      assert ns.synchronized == nil
    end
  end

  describe "to_json/1" do
    test "serializes full nameserver struct" do
      ns = %Nameserver{name: "ns1.example.com", primary: true, hidden: false, synchronized: true}

      json = Nameserver.to_json(ns)

      assert json == %{name: "ns1.example.com", primary: true, hidden: false, synchronized: true}
    end

    test "omits nil fields" do
      ns = %Nameserver{name: "ns1.example.com", primary: true}

      json = Nameserver.to_json(ns)

      assert json == %{name: "ns1.example.com", primary: true}
      refute Map.has_key?(json, :hidden)
      refute Map.has_key?(json, :synchronized)
    end

    test "passes through plain maps unchanged" do
      map = %{name: "ns1.example.com", primary: true}
      assert Nameserver.to_json(map) == map
    end
  end
end
