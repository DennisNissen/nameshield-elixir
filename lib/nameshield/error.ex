defmodule Nameshield.Error do
  @moduledoc """
  Represents an error returned by the Nameshield API.
  """

  @type t :: %__MODULE__{
          status: integer() | nil,
          message: String.t() | nil,
          errors: [map()] | nil,
          raw: any()
        }

  defstruct [:status, :message, :errors, :raw]

  @doc false
  def from_response(status, body) when is_map(body) do
    %__MODULE__{
      status: status,
      message: body["message"],
      errors: body["errors"],
      raw: body
    }
  end

  def from_response(status, body) do
    %__MODULE__{
      status: status,
      message: "Unexpected response",
      raw: body
    }
  end

  @doc false
  def from_exception(exception) do
    %__MODULE__{
      message: Exception.message(exception),
      raw: exception
    }
  end
end
