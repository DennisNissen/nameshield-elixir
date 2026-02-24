defmodule Nameshield.Domains.Schemas.DomainCheckTest do
  use ExUnit.Case, async: true

  alias Nameshield.Domains.Schemas.DomainCheck

  describe "from_json/1" do
    test "parses full availability response" do
      json = %{
        "available" => true,
        "dpmlExists" => false,
        "premium" => true,
        "trademarkExists" => false,
        "reserved" => false,
        "collision" => false,
        "launchDate" => "2025-06-01"
      }

      check = DomainCheck.from_json(json)

      assert check.available == true
      assert check.dpml_exists == false
      assert check.premium == true
      assert check.trademark_exists == false
      assert check.reserved == false
      assert check.collision == false
      assert check.launch_date == "2025-06-01"
    end

    test "handles minimal response with only required fields" do
      json = %{"available" => false}

      check = DomainCheck.from_json(json)

      assert check.available == false
      assert check.dpml_exists == nil
      assert check.premium == nil
      assert check.trademark_exists == nil
      assert check.reserved == nil
      assert check.collision == nil
      assert check.launch_date == nil
    end
  end
end
