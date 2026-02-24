defmodule NameshieldTest do
  use ExUnit.Case, async: true

  describe "client/1" do
    test "returns a Client struct with defaults" do
      client = Nameshield.client(token: "abc123")

      assert %Nameshield.Client{} = client
      assert client.token == "abc123"
      assert client.base_url == "https://api.nameshield.net"
    end

    test "accepts OTE environment" do
      client = Nameshield.client(token: "abc123", environment: :ote)

      assert client.base_url == "https://ote-api.nameshield.net"
    end

    test "accepts custom base URL" do
      client = Nameshield.client(token: "abc123", base_url: "http://localhost:4000")

      assert client.base_url == "http://localhost:4000"
    end

    test "returns client with no token when none provided" do
      client = Nameshield.client()

      assert client.token == nil
      assert client.base_url == "https://api.nameshield.net"
    end
  end
end
