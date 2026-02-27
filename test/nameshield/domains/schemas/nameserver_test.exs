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

    test "serializes nameserver with only name" do
      ns = %Nameserver{name: "ns1.example.com"}
      json = Nameserver.to_json(ns)
      assert json == %{name: "ns1.example.com"}
      refute Map.has_key?(json, :primary)
      refute Map.has_key?(json, :hidden)
      refute Map.has_key?(json, :synchronized)
    end

    test "includes false values (not omitted like nil)" do
      ns = %Nameserver{name: "ns1.example.com", primary: false, hidden: false, synchronized: false}
      json = Nameserver.to_json(ns)

      assert json[:primary] == false
      assert json[:hidden] == false
      assert json[:synchronized] == false
    end
  end

  describe "round-trip" do
    test "from_json -> struct -> to_json preserves data" do
      original = %{
        "name" => "ns1.example.com",
        "primary" => true,
        "hidden" => false,
        "synchronized" => true
      }

      ns = Nameserver.from_json(original)
      json = Nameserver.to_json(ns)

      assert json[:name] == original["name"]
      assert json[:primary] == original["primary"]
      assert json[:hidden] == original["hidden"]
      assert json[:synchronized] == original["synchronized"]
    end
  end
end
