defmodule Nameshield.DNS.Schemas.DnssecKeyTest do
  use ExUnit.Case, async: true

  alias Nameshield.DNS.Schemas.DnssecKey

  describe "from_json/1" do
    test "parses full DNSSEC key response" do
      json = %{
        "id" => 42,
        "domain" => "example.com",
        "keytag" => 12345,
        "flags" => 257,
        "algorithm" => 13,
        "digest" => "ABCDEF1234567890",
        "digest_type" => 2,
        "public_key" => "AwEAAb...",
        "status" => "PUBLISHED",
        "created_at" => "2025-01-01T00:00:00Z",
        "published_at" => "2025-01-01T01:00:00Z",
        "deleted_at" => nil,
        "unpublished_at" => nil
      }

      key = DnssecKey.from_json(json)

      assert key.id == 42
      assert key.domain == "example.com"
      assert key.keytag == 12345
      assert key.flags == 257
      assert key.algorithm == 13
      assert key.digest == "ABCDEF1234567890"
      assert key.digest_type == 2
      assert key.public_key == "AwEAAb..."
      assert key.status == "PUBLISHED"
      assert key.created_at == "2025-01-01T00:00:00Z"
      assert key.published_at == "2025-01-01T01:00:00Z"
      assert key.deleted_at == nil
      assert key.unpublished_at == nil
    end

    test "handles minimal key" do
      json = %{"id" => 1, "status" => "PENDING_PUBLISH"}

      key = DnssecKey.from_json(json)

      assert key.id == 1
      assert key.status == "PENDING_PUBLISH"
      assert key.domain == nil
      assert key.algorithm == nil
      assert key.public_key == nil
    end

    test "parses unpublished key with timestamps" do
      json = %{
        "id" => 99,
        "domain" => "old.com",
        "status" => "UNPUBLISHED",
        "created_at" => "2024-01-01T00:00:00Z",
        "published_at" => "2024-01-01T01:00:00Z",
        "unpublished_at" => "2025-06-01T00:00:00Z",
        "deleted_at" => "2025-06-01T00:00:00Z"
      }

      key = DnssecKey.from_json(json)

      assert key.status == "UNPUBLISHED"
      assert key.unpublished_at == "2025-06-01T00:00:00Z"
      assert key.deleted_at == "2025-06-01T00:00:00Z"
    end

    test "parses all status values" do
      for status <- ["PENDING_PUBLISH", "PUBLISHED", "PENDING_UNPUBLISH", "UNPUBLISHED"] do
        json = %{"id" => 1, "status" => status}
        key = DnssecKey.from_json(json)
        assert key.status == status
      end
    end

    test "parses different algorithm values" do
      for algo <- [5, 7, 8, 10, 13, 14] do
        json = %{"id" => 1, "algorithm" => algo}
        key = DnssecKey.from_json(json)
        assert key.algorithm == algo
      end
    end
  end
end
