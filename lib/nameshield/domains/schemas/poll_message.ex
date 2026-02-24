defmodule Nameshield.Domains.Schemas.PollMessage do
  @moduledoc """
  Represents a poll message from a domain registry.
  """

  @type t :: %__MODULE__{
          id: integer() | nil,
          date: String.t() | nil,
          customer_id: integer() | nil,
          action: String.t() | nil,
          type: String.t() | nil,
          object_id: String.t() | nil,
          name: String.t() | nil,
          message: String.t() | nil,
          details: map() | nil
        }

  defstruct [:id, :date, :customer_id, :action, :type, :object_id, :name, :message, :details]

  @doc false
  def from_json(json) when is_map(json) do
    %__MODULE__{
      id: json["id"],
      date: json["date"],
      customer_id: json["customerId"],
      action: json["action"],
      type: json["type"],
      object_id: json["objectId"],
      name: json["name"],
      message: json["message"],
      details: json["details"]
    }
  end
end
