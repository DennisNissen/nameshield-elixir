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
  end
end
