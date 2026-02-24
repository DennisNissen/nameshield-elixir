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
  end
end
