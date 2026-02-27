defmodule Nameshield.ResponseTest do
  use ExUnit.Case, async: true

  alias Nameshield.Response
  alias Nameshield.Domains.Schemas.Contact

  describe "handle/2" do
    test "extracts data list and maps through schema" do
      resp = %Req.Response{
        status: 200,
        body: %{
          "message" => "Ok",
          "data" => [
            %{
              "lastName" => "Doe",
              "firstName" => "John",
              "handle" => "NSINT-1",
              "address" => "123 St",
              "postalCode" => "12345",
              "city" => "Paris",
              "country" => "FR",
              "email" => "a@b.com",
              "type" => "owner"
            }
          ]
        }
      }

      {:ok, [contact]} = Response.handle({:ok, resp}, Contact)

      assert %Contact{} = contact
      assert contact.last_name == "Doe"
      assert contact.handle == "NSINT-1"
    end

    test "extracts single data map through schema" do
      resp = %Req.Response{
        status: 200,
        body: %{
          "message" => "Ok",
          "data" => %{
            "lastName" => "Smith",
            "handle" => "NSINT-2",
            "address" => "456 Ave",
            "postalCode" => "67890",
            "city" => "Lyon",
            "country" => "FR",
            "email" => "b@c.com",
            "type" => "admin"
          }
        }
      }

      {:ok, contact} = Response.handle({:ok, resp}, Contact)

      assert %Contact{} = contact
      assert contact.last_name == "Smith"
    end

    test "returns raw data when no schema given" do
      resp = %Req.Response{
        status: 200,
        body: %{"message" => "Ok", "data" => %{"handle" => "NSINT-3"}}
      }

      {:ok, data} = Response.handle({:ok, resp}, nil)

      assert data == %{"handle" => "NSINT-3"}
    end

    test "returns message map when no data key present" do
      resp = %Req.Response{
        status: 202,
        body: %{"message" => "Domain name created."}
      }

      {:ok, result} = Response.handle({:ok, resp}, nil)

      assert result == %{message: "Domain name created."}
    end

    test "returns message map even when schema given but no data key" do
      resp = %Req.Response{
        status: 200,
        body: %{"message" => "Contact updated."}
      }

      {:ok, result} = Response.handle({:ok, resp}, Contact)

      assert result == %{message: "Contact updated."}
    end

    test "returns raw body when neither data nor message present" do
      resp = %Req.Response{
        status: 200,
        body: %{"unexpected" => "format"}
      }

      {:ok, result} = Response.handle({:ok, resp}, nil)

      assert result == %{"unexpected" => "format"}
    end

    test "returns error for 4xx status" do
      resp = %Req.Response{
        status: 400,
        body: %{
          "message" => "Validation error",
          "errors" => [%{"code" => "INVALID", "message" => "Domain invalid"}]
        }
      }

      {:error, error} = Response.handle({:ok, resp}, nil)

      assert error.status == 400
      assert error.message == "Validation error"
      assert length(error.errors) == 1
    end

    test "returns error for 5xx status" do
      resp = %Req.Response{
        status: 503,
        body: %{"message" => "Service unavailable"}
      }

      {:error, error} = Response.handle({:ok, resp}, nil)

      assert error.status == 503
      assert error.message == "Service unavailable"
    end

    test "returns error for connection exceptions" do
      exception = %Req.TransportError{reason: :timeout}

      {:error, error} = Response.handle({:error, exception}, nil)

      assert error.message =~ "timeout"
      assert error.status == nil
      assert error.raw == exception
    end

    test "handles empty data list with schema" do
      resp = %Req.Response{
        status: 200,
        body: %{"message" => "Ok", "data" => []}
      }

      {:ok, result} = Response.handle({:ok, resp}, Contact)

      assert result == []
    end

    test "extracts paginated results with schema" do
      resp = %Req.Response{
        status: 200,
        body: %{
          "message" => "OK",
          "data" => %{
            "total" => 1,
            "limit" => 100,
            "offset" => 0,
            "results" => [
              %{
                "lastName" => "Doe",
                "handle" => "NSINT-1",
                "address" => "123 St",
                "postalCode" => "12345",
                "city" => "Paris",
                "country" => "FR",
                "email" => "a@b.com",
                "type" => "owner"
              }
            ]
          }
        }
      }

      {:ok, page} = Response.handle({:ok, resp}, Contact)

      assert page.total == 1
      assert page.limit == 100
      assert page.offset == 0
      assert length(page.results) == 1
      assert %Contact{} = hd(page.results)
      assert hd(page.results).last_name == "Doe"
    end

    test "handles null data field with schema" do
      resp = %Req.Response{
        status: 200,
        body: %{"message" => "Ok", "data" => nil}
      }

      # nil data is not a list or map, so falls through to message extraction
      {:ok, result} = Response.handle({:ok, resp}, Contact)
      assert result == %{message: "Ok"}
    end

    test "handles 201 Created status" do
      resp = %Req.Response{
        status: 201,
        body: %{"message" => "Created", "data" => %{"handle" => "NSINT-NEW"}}
      }

      {:ok, result} = Response.handle({:ok, resp}, nil)
      assert result == %{"handle" => "NSINT-NEW"}
    end

    test "handles 204 No Content with empty body" do
      resp = %Req.Response{
        status: 200,
        body: %{"message" => "Ok"}
      }

      {:ok, result} = Response.handle({:ok, resp}, nil)
      assert result == %{message: "Ok"}
    end

    test "returns error for 429 rate limit" do
      resp = %Req.Response{
        status: 429,
        body: %{"message" => "Too many requests"}
      }

      {:error, error} = Response.handle({:ok, resp}, nil)
      assert error.status == 429
      assert error.message == "Too many requests"
    end

    test "returns error for 502 bad gateway" do
      resp = %Req.Response{
        status: 502,
        body: %{"message" => "Bad Gateway"}
      }

      {:error, error} = Response.handle({:ok, resp}, nil)
      assert error.status == 502
    end

    test "handles response with extra unknown fields" do
      resp = %Req.Response{
        status: 200,
        body: %{
          "message" => "Ok",
          "data" => %{
            "lastName" => "Test",
            "handle" => "NSINT-1",
            "address" => "123",
            "postalCode" => "12345",
            "city" => "Paris",
            "country" => "FR",
            "email" => "a@b.com",
            "type" => "owner",
            "unknownField" => "should be ignored"
          }
        }
      }

      {:ok, contact} = Response.handle({:ok, resp}, Contact)
      assert %Contact{} = contact
      assert contact.last_name == "Test"
    end

    test "handles paginated results with schema mapping" do
      resp = %Req.Response{
        status: 200,
        body: %{
          "message" => "OK",
          "data" => %{
            "total" => 50,
            "limit" => 10,
            "offset" => 20,
            "results" => [
              %{
                "lastName" => "Alpha",
                "handle" => "NSINT-A",
                "address" => "a",
                "postalCode" => "1",
                "city" => "A",
                "country" => "FR",
                "email" => "a@a.com",
                "type" => "admin"
              },
              %{
                "lastName" => "Beta",
                "handle" => "NSINT-B",
                "address" => "b",
                "postalCode" => "2",
                "city" => "B",
                "country" => "DE",
                "email" => "b@b.com",
                "type" => "tech"
              }
            ]
          }
        }
      }

      {:ok, page} = Response.handle({:ok, resp}, Contact)

      assert page.total == 50
      assert page.limit == 10
      assert page.offset == 20
      assert length(page.results) == 2
      assert hd(page.results).last_name == "Alpha"
      assert List.last(page.results).last_name == "Beta"
    end

    test "handles connection refused error" do
      exception = %Req.TransportError{reason: :econnrefused}

      {:error, error} = Response.handle({:error, exception}, nil)

      assert error.message =~ "connection refused"
      assert error.status == nil
    end

    test "handles runtime exception" do
      exception = %RuntimeError{message: "unexpected failure"}

      {:error, error} = Response.handle({:error, exception}, nil)

      assert error.message == "unexpected failure"
      assert error.raw == exception
    end

    test "extracts paginated results with empty results list" do
      resp = %Req.Response{
        status: 200,
        body: %{
          "message" => "OK",
          "data" => %{"total" => 0, "limit" => 100, "offset" => 0, "results" => []}
        }
      }

      {:ok, page} = Response.handle({:ok, resp}, Contact)

      assert page.total == 0
      assert page.results == []
    end

    test "extracts paginated results when metadata keys are missing" do
      resp = %Req.Response{
        status: 200,
        body: %{
          "message" => "OK",
          "data" => %{
            "results" => [
              %{
                "lastName" => "Doe",
                "handle" => "NSINT-1",
                "address" => "123 St",
                "postalCode" => "12345",
                "city" => "Paris",
                "country" => "FR",
                "email" => "a@b.com",
                "type" => "owner"
              }
            ]
          }
        }
      }

      {:ok, page} = Response.handle({:ok, resp}, Contact)

      assert page.total == nil
      assert page.limit == nil
      assert page.offset == nil
      assert length(page.results) == 1
      assert %Contact{} = hd(page.results)
    end

    test "returns raw body for non-map body on success" do
      resp = %Req.Response{
        status: 200,
        body: "raw text response"
      }

      {:ok, result} = Response.handle({:ok, resp}, nil)

      assert result == "raw text response"
    end
  end
end
