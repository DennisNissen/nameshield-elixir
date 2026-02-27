defmodule Nameshield.DNS.Schemas.RecordTest do
  use ExUnit.Case, async: true

  alias Nameshield.DNS.Schemas.Record

  describe "from_json/1" do
    test "parses full record response" do
      json = %{
        "id" => 123,
        "zone" => "example.com",
        "name" => "www",
        "type" => "A",
        "ttl" => 3600,
        "data" => "192.0.2.1",
        "created_at" => "2025-01-01T00:00:00Z",
        "modified_at" => "2025-06-15T12:00:00Z",
        "modified_by" => "admin@example.com",
        "comment" => "Web server",
        "routing" => %{"policy" => "weighted", "weight" => 50},
        "tags" => [
          %{"tag" => "env", "value" => "production"},
          %{"tag" => "team", "value" => "infra"}
        ]
      }

      record = Record.from_json(json)

      assert record.id == 123
      assert record.zone == "example.com"
      assert record.name == "www"
      assert record.type == "A"
      assert record.ttl == 3600
      assert record.data == "192.0.2.1"
      assert record.created_at == "2025-01-01T00:00:00Z"
      assert record.modified_at == "2025-06-15T12:00:00Z"
      assert record.modified_by == "admin@example.com"
      assert record.comment == "Web server"
      assert record.routing == %{"policy" => "weighted", "weight" => 50}
      assert length(record.tags) == 2
      assert hd(record.tags).tag == "env"
      assert hd(record.tags).value == "production"
    end

    test "handles minimal record" do
      json = %{"name" => "www", "type" => "A", "data" => "192.0.2.1"}

      record = Record.from_json(json)

      assert record.name == "www"
      assert record.type == "A"
      assert record.data == "192.0.2.1"
      assert record.id == nil
      assert record.ttl == nil
      assert record.tags == nil
      assert record.routing == nil
    end

    test "handles empty tags list" do
      json = %{"name" => "www", "type" => "A", "data" => "1.2.3.4", "tags" => []}

      record = Record.from_json(json)
      assert record.tags == []
    end

    test "handles comment as nested object" do
      json = %{
        "name" => "www",
        "type" => "A",
        "data" => "1.2.3.4",
        "comment" => %{
          "value" => "Web server entry",
          "modified_at" => "2025-06-15T12:00:00Z",
          "modified_by" => "admin@example.com"
        }
      }

      record = Record.from_json(json)

      assert record.comment["value"] == "Web server entry"
      assert record.comment["modified_at"] == "2025-06-15T12:00:00Z"
      assert record.comment["modified_by"] == "admin@example.com"
    end

    test "handles nil tags value" do
      json = %{"name" => "www", "type" => "A", "data" => "1.2.3.4", "tags" => nil}

      record = Record.from_json(json)
      assert record.tags == nil
    end

    test "parses MX record" do
      json = %{
        "id" => 10,
        "zone" => "example.com",
        "name" => "@",
        "type" => "MX",
        "data" => "10 mail.example.com",
        "ttl" => 3600
      }

      record = Record.from_json(json)
      assert record.type == "MX"
      assert record.data == "10 mail.example.com"
    end

    test "parses CNAME record" do
      json = %{
        "id" => 11,
        "name" => "www",
        "type" => "CNAME",
        "data" => "example.com"
      }

      record = Record.from_json(json)
      assert record.type == "CNAME"
      assert record.data == "example.com"
    end

    test "parses TXT record with SPF data" do
      json = %{
        "id" => 12,
        "name" => "@",
        "type" => "TXT",
        "data" => "v=spf1 include:_spf.google.com ~all"
      }

      record = Record.from_json(json)
      assert record.type == "TXT"
      assert record.data =~ "v=spf1"
    end

    test "parses AAAA record" do
      json = %{
        "id" => 13,
        "name" => "www",
        "type" => "AAAA",
        "data" => "2001:db8::1"
      }

      record = Record.from_json(json)
      assert record.type == "AAAA"
      assert record.data == "2001:db8::1"
    end

    test "parses record with geolocation routing" do
      json = %{
        "id" => 14,
        "name" => "cdn",
        "type" => "A",
        "data" => "192.0.2.1",
        "routing" => %{"policy" => "geolocation", "continent" => "EU"}
      }

      record = Record.from_json(json)
      assert record.routing["policy"] == "geolocation"
      assert record.routing["continent"] == "EU"
    end

    test "handles extra unknown fields gracefully" do
      json = %{
        "id" => 15,
        "name" => "www",
        "type" => "A",
        "data" => "1.2.3.4",
        "unknown_field" => "should not crash"
      }

      record = Record.from_json(json)
      assert record.id == 15
      assert record.name == "www"
    end
  end
end
