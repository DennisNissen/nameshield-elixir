defmodule Nameshield.Domains.GluerecordsTest do
  use ExUnit.Case, async: true

  alias Nameshield.Client
  alias Nameshield.Domains.Gluerecords

  defp client_with_plug(plug) do
    Client.new(token: "test-token", req_options: [plug: plug])
  end

  describe "list/2" do
    test "lists gluerecords for a domain" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/registrar/v2/domains/example.com/gluerecords"

        body = %{
          message: "Ok",
          data: [
            %{domain: "example.com", name: "ns1.example.com", ipv4: ["192.0.2.1"], ipv6: []},
            %{domain: "example.com", name: "ns2.example.com", ipv4: ["192.0.2.2"], ipv6: []}
          ]
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, gluerecords} = Gluerecords.list(client, "example.com")

      assert length(gluerecords) == 2
      assert hd(gluerecords).name == "ns1.example.com"
      assert hd(gluerecords).ipv4 == ["192.0.2.1"]
    end
  end

  describe "create/3" do
    test "creates a gluerecord" do
      plug = fn conn ->
        assert conn.method == "POST"
        assert conn.request_path == "/registrar/v2/domains/example.com/gluerecords"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["name"] == "ns1.example.com"
        assert decoded["ipv4"] == ["192.0.2.1"]

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Gluerecord creation pending."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Gluerecords.create(client, "example.com", %{
          name: "ns1.example.com",
          ipv4: ["192.0.2.1"]
        })

      assert result.message == "Gluerecord creation pending."
    end
  end

  describe "get/3" do
    test "gets a specific gluerecord" do
      plug = fn conn ->
        assert conn.method == "GET"
        assert conn.request_path == "/registrar/v2/domains/example.com/gluerecords/ns1.example.com"

        body = %{
          message: "Ok",
          data: %{
            domain: "example.com",
            name: "ns1.example.com",
            ipv4: ["192.0.2.1"],
            ipv6: ["2001:db8::1"]
          }
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end

      client = client_with_plug(plug)
      {:ok, gluerecord} = Gluerecords.get(client, "example.com", "ns1.example.com")

      assert gluerecord.name == "ns1.example.com"
      assert gluerecord.ipv6 == ["2001:db8::1"]
    end
  end

  describe "update/4" do
    test "updates a gluerecord" do
      plug = fn conn ->
        assert conn.method == "PUT"
        assert conn.request_path == "/registrar/v2/domains/example.com/gluerecords/ns1.example.com"

        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["ipv4"] == ["192.0.2.99"]

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Gluerecord update pending."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Gluerecords.update(client, "example.com", "ns1.example.com", %{ipv4: ["192.0.2.99"]})

      assert result.message == "Gluerecord update pending."
    end
  end

  describe "delete/3" do
    test "deletes a gluerecord" do
      plug = fn conn ->
        assert conn.method == "DELETE"
        assert conn.request_path == "/registrar/v2/domains/example.com/gluerecords/ns1.example.com"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Gluerecord deletion pending."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Gluerecords.delete(client, "example.com", "ns1.example.com")
      assert result.message == "Gluerecord deletion pending."
    end
  end

  describe "list/2 edge cases" do
    test "returns empty list when no gluerecords" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Ok", data: []}))
      end

      client = client_with_plug(plug)
      {:ok, gluerecords} = Gluerecords.list(client, "example.com")
      assert gluerecords == []
    end

    test "returns error for nonexistent domain" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Domain not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Gluerecords.list(client, "nonexistent.com")
      assert error.status == 404
    end
  end

  describe "create/3 edge cases" do
    test "creates dual-stack gluerecord with both ipv4 and ipv6" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["name"] == "ns1.example.com"
        assert decoded["ipv4"] == ["192.0.2.1", "192.0.2.2"]
        assert decoded["ipv6"] == ["2001:db8::1", "2001:db8::2"]

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Gluerecord creation pending."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Gluerecords.create(client, "example.com", %{
          name: "ns1.example.com",
          ipv4: ["192.0.2.1", "192.0.2.2"],
          ipv6: ["2001:db8::1", "2001:db8::2"]
        })

      assert result.message == "Gluerecord creation pending."
    end

    test "creates gluerecord with ipv6 only" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["ipv6"] == ["2001:db8::1"]

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Gluerecord creation pending."}))
      end

      client = client_with_plug(plug)

      {:ok, _} =
        Gluerecords.create(client, "example.com", %{
          name: "ns1.example.com",
          ipv6: ["2001:db8::1"]
        })
    end

    test "create returns error for conflict" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(409, Jason.encode!(%{message: "Gluerecord already exists"}))
      end

      client = client_with_plug(plug)

      {:error, error} =
        Gluerecords.create(client, "example.com", %{
          name: "ns1.example.com",
          ipv4: ["192.0.2.1"]
        })

      assert error.status == 409
    end
  end

  describe "get/3 error handling" do
    test "returns error for nonexistent gluerecord" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Gluerecord not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Gluerecords.get(client, "example.com", "ns99.example.com")
      assert error.status == 404
    end
  end

  describe "update/4 edge cases" do
    test "updates both ipv4 and ipv6" do
      plug = fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        decoded = Jason.decode!(body)
        assert decoded["ipv4"] == ["10.0.0.1"]
        assert decoded["ipv6"] == ["2001:db8::99"]

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(202, Jason.encode!(%{message: "Gluerecord update pending."}))
      end

      client = client_with_plug(plug)

      {:ok, result} =
        Gluerecords.update(client, "example.com", "ns1.example.com", %{
          ipv4: ["10.0.0.1"],
          ipv6: ["2001:db8::99"]
        })

      assert result.message == "Gluerecord update pending."
    end
  end

  describe "delete/3 error handling" do
    test "returns error for nonexistent gluerecord" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{message: "Gluerecord not found"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Gluerecords.delete(client, "example.com", "ns99.example.com")
      assert error.status == 404
    end
  end

  describe "retry/3" do
    test "retries a failed gluerecord operation" do
      plug = fn conn ->
        assert conn.method == "POST"

        assert conn.request_path ==
                 "/registrar/v2/domains/example.com/gluerecords/ns1.example.com/retry"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{message: "Retry initiated."}))
      end

      client = client_with_plug(plug)
      {:ok, result} = Gluerecords.retry(client, "example.com", "ns1.example.com")
      assert result.message == "Retry initiated."
    end

    test "retry returns error when no pending operation" do
      plug = fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(400, Jason.encode!(%{message: "No pending operation to retry"}))
      end

      client = client_with_plug(plug)
      {:error, error} = Gluerecords.retry(client, "example.com", "ns1.example.com")
      assert error.status == 400
    end
  end
end
