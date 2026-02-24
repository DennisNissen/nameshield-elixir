defmodule Nameshield.Domains.Schemas.GluerecordTest do
  use ExUnit.Case, async: true

  alias Nameshield.Domains.Schemas.Gluerecord

  describe "from_json/1" do
    test "parses full gluerecord" do
      json = %{
        "domain" => "example.com",
        "name" => "ns1.example.com",
        "ipv4" => ["192.0.2.1", "192.0.2.2"],
        "ipv6" => ["2001:db8::1"]
      }

      gr = Gluerecord.from_json(json)

      assert gr.domain == "example.com"
      assert gr.name == "ns1.example.com"
      assert gr.ipv4 == ["192.0.2.1", "192.0.2.2"]
      assert gr.ipv6 == ["2001:db8::1"]
    end

    test "handles gluerecord with empty IP lists" do
      json = %{
        "domain" => "example.com",
        "name" => "ns1.example.com",
        "ipv4" => [],
        "ipv6" => []
      }

      gr = Gluerecord.from_json(json)

      assert gr.ipv4 == []
      assert gr.ipv6 == []
    end

    test "handles gluerecord with missing IP fields" do
      json = %{"domain" => "example.com", "name" => "ns1.example.com"}

      gr = Gluerecord.from_json(json)

      assert gr.ipv4 == nil
      assert gr.ipv6 == nil
    end
  end
end
