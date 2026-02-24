defmodule Nameshield.Response do
  @moduledoc false

  alias Nameshield.Error

  @doc """
  Handles a Req response, parsing the JSON body and optionally
  converting the `data` field through the given schema module.

  The Nameshield API returns JSON envelopes like:

      {"message": "Ok", "data": [...]}

  For mutation endpoints (POST/PUT/DELETE) the response is often just:

      {"message": "Domain name created."}
  """
  @spec handle({:ok, Req.Response.t()} | {:error, Exception.t()}, module() | nil) ::
          {:ok, any()} | {:error, Error.t()}
  def handle({:ok, %Req.Response{status: status, body: body}}, schema)
      when status in 200..299 do
    data = extract_data(body, schema)
    {:ok, data}
  end

  def handle({:ok, %Req.Response{status: status, body: body}}, _schema) do
    {:error, Error.from_response(status, body)}
  end

  def handle({:error, exception}, _schema) do
    {:error, Error.from_exception(exception)}
  end

  defp extract_data(%{"data" => data}, schema) when not is_nil(schema) and is_list(data) do
    Enum.map(data, &schema.from_json/1)
  end

  defp extract_data(%{"data" => %{"results" => results} = data}, schema)
       when not is_nil(schema) and is_list(results) do
    %{
      total: data["total"],
      limit: data["limit"],
      offset: data["offset"],
      results: Enum.map(results, &schema.from_json/1)
    }
  end

  defp extract_data(%{"data" => data}, schema) when not is_nil(schema) and is_map(data) do
    schema.from_json(data)
  end

  defp extract_data(%{"data" => data}, nil) do
    data
  end

  defp extract_data(%{"message" => message}, _schema) do
    %{message: message}
  end

  defp extract_data(body, _schema) do
    body
  end
end
