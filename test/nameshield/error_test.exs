defmodule Nameshield.ErrorTest do
  use ExUnit.Case, async: true

  alias Nameshield.Error

  describe "from_response/2" do
    test "extracts message and errors from API error body" do
      body = %{
        "message" => "Validation failed",
        "errors" => [
          %{"code" => "DOMAIN_INVALID", "message" => "Domain format invalid", "details" => "missing TLD"}
        ]
      }

      error = Error.from_response(400, body)

      assert error.status == 400
      assert error.message == "Validation failed"
      assert length(error.errors) == 1
      assert error.raw == body
    end

    test "handles error body without errors array" do
      body = %{"message" => "Unauthorized"}

      error = Error.from_response(401, body)

      assert error.status == 401
      assert error.message == "Unauthorized"
      assert error.errors == nil
    end

    test "handles non-map body (e.g. raw string)" do
      error = Error.from_response(500, "Internal Server Error")

      assert error.status == 500
      assert error.message == "Unexpected response"
      assert error.raw == "Internal Server Error"
    end

    test "handles nil body" do
      error = Error.from_response(204, nil)

      assert error.status == 204
      assert error.message == "Unexpected response"
      assert error.raw == nil
    end
  end

    test "handles multiple error objects in array" do
      body = %{
        "message" => "Multiple validation errors",
        "errors" => [
          %{"code" => "DOMAIN_INVALID", "message" => "Domain format invalid"},
          %{"code" => "PERIOD_INVALID", "message" => "Period out of range"},
          %{"code" => "OWNER_REQUIRED", "message" => "Owner handle is required"}
        ]
      }

      error = Error.from_response(422, body)

      assert error.status == 422
      assert error.message == "Multiple validation errors"
      assert length(error.errors) == 3
      assert Enum.at(error.errors, 2)["code"] == "OWNER_REQUIRED"
    end

    test "handles empty errors array" do
      body = %{"message" => "Error", "errors" => []}

      error = Error.from_response(400, body)

      assert error.status == 400
      assert error.message == "Error"
      assert error.errors == []
    end

    test "handles empty map body" do
      error = Error.from_response(500, %{})

      assert error.status == 500
      assert error.message == nil
      assert error.errors == nil
      assert error.raw == %{}
    end

    test "handles integer body" do
      error = Error.from_response(500, 0)

      assert error.status == 500
      assert error.message == "Unexpected response"
      assert error.raw == 0
    end

    test "handles list body" do
      error = Error.from_response(500, [1, 2, 3])

      assert error.status == 500
      assert error.message == "Unexpected response"
      assert error.raw == [1, 2, 3]
    end

    test "preserves raw body for debugging" do
      body = %{"message" => "Forbidden", "requestId" => "abc-123"}

      error = Error.from_response(403, body)

      assert error.raw == body
      assert error.raw["requestId"] == "abc-123"
    end
  end

  describe "from_exception/1" do
    test "wraps a transport error" do
      exception = %Req.TransportError{reason: :econnrefused}

      error = Error.from_exception(exception)

      assert error.message =~ "connection refused"
      assert error.status == nil
      assert error.errors == nil
      assert error.raw == exception
    end

    test "wraps a generic runtime error" do
      exception = %RuntimeError{message: "something went wrong"}

      error = Error.from_exception(exception)

      assert error.message == "something went wrong"
      assert error.raw == exception
    end

    test "wraps a timeout error" do
      exception = %Req.TransportError{reason: :timeout}

      error = Error.from_exception(exception)

      assert error.message =~ "timeout"
      assert error.status == nil
      assert error.raw == exception
    end

    test "wraps an nxdomain error" do
      exception = %Req.TransportError{reason: :nxdomain}

      error = Error.from_exception(exception)

      assert is_binary(error.message)
      assert error.status == nil
    end
  end
end
