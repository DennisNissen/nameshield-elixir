defmodule Nameshield.DNS.Schemas.TagTest do
  use ExUnit.Case, async: true

  alias Nameshield.DNS.Schemas.Tag

  describe "from_json/1" do
    test "parses tag" do
      json = %{"tag" => "env", "value" => "production"}

      tag = Tag.from_json(json)

      assert tag.tag == "env"
      assert tag.value == "production"
    end

    test "handles missing value" do
      json = %{"tag" => "flag"}

      tag = Tag.from_json(json)

      assert tag.tag == "flag"
      assert tag.value == nil
    end
  end

  describe "to_json/1" do
    test "serializes Tag struct" do
      tag = %Tag{tag: "env", value: "prod"}

      assert Tag.to_json(tag) == %{tag: "env", value: "prod"}
    end

    test "passes through plain maps" do
      map = %{tag: "env", value: "prod"}
      assert Tag.to_json(map) == map
    end

    test "serializes Tag with nil value" do
      tag = %Tag{tag: "flag", value: nil}
      json = Tag.to_json(tag)

      assert json == %{tag: "flag", value: nil}
    end
  end

  describe "from_json/1 edge cases" do
    test "handles empty tag name" do
      json = %{"tag" => "", "value" => "test"}
      tag = Tag.from_json(json)
      assert tag.tag == ""
      assert tag.value == "test"
    end

    test "handles both fields missing" do
      json = %{}
      tag = Tag.from_json(json)
      assert tag.tag == nil
      assert tag.value == nil
    end
  end

  describe "round-trip" do
    test "from_json -> struct -> to_json preserves data" do
      original = %{"tag" => "region", "value" => "eu-west-1"}

      tag = Tag.from_json(original)
      json = Tag.to_json(tag)

      assert json[:tag] == original["tag"]
      assert json[:value] == original["value"]
    end
  end
end
