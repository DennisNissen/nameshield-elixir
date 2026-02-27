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
  end
end
