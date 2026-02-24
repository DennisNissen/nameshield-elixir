defmodule Nameshield.Domains.Schemas.PollMessageTest do
  use ExUnit.Case, async: true

  alias Nameshield.Domains.Schemas.PollMessage

  describe "from_json/1" do
    test "parses full poll message" do
      json = %{
        "id" => 123,
        "date" => "2025-01-15T10:30:00Z",
        "customerId" => 42,
        "action" => "TRANSFER",
        "type" => "DOMAIN",
        "objectId" => "example.com",
        "name" => "example.com",
        "message" => "Transfer completed",
        "details" => %{"status" => "completed", "registrar" => "OtherReg"}
      }

      msg = PollMessage.from_json(json)

      assert msg.id == 123
      assert msg.date == "2025-01-15T10:30:00Z"
      assert msg.customer_id == 42
      assert msg.action == "TRANSFER"
      assert msg.type == "DOMAIN"
      assert msg.object_id == "example.com"
      assert msg.name == "example.com"
      assert msg.message == "Transfer completed"
      assert msg.details == %{"status" => "completed", "registrar" => "OtherReg"}
    end

    test "handles minimal poll message" do
      json = %{"id" => 456, "message" => "Something happened"}

      msg = PollMessage.from_json(json)

      assert msg.id == 456
      assert msg.message == "Something happened"
      assert msg.date == nil
      assert msg.customer_id == nil
      assert msg.action == nil
      assert msg.type == nil
      assert msg.object_id == nil
      assert msg.name == nil
      assert msg.details == nil
    end
  end
end
