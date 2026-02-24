defmodule Nameshield.DNS.Schemas.Record do
  @moduledoc """
  Represents a DNS record in the Nameshield DNS API.
  """

  alias Nameshield.DNS.Schemas.Tag

  @type t :: %__MODULE__{
          id: integer() | nil,
          zone: String.t() | nil,
          name: String.t() | nil,
          type: String.t() | nil,
          ttl: integer() | nil,
          data: String.t() | nil,
          created_at: String.t() | nil,
          modified_at: String.t() | nil,
          modified_by: String.t() | nil,
          comment: String.t() | nil,
          routing: map() | nil,
          tags: [Tag.t()] | nil
        }

  defstruct [
    :id,
    :zone,
    :name,
    :type,
    :ttl,
    :data,
    :created_at,
    :modified_at,
    :modified_by,
    :comment,
    :routing,
    :tags
  ]

  @doc false
  def from_json(json) when is_map(json) do
    tags =
      case json["tags"] do
        list when is_list(list) -> Enum.map(list, &Tag.from_json/1)
        _ -> nil
      end

    %__MODULE__{
      id: json["id"],
      zone: json["zone"],
      name: json["name"],
      type: json["type"],
      ttl: json["ttl"],
      data: json["data"],
      created_at: json["created_at"],
      modified_at: json["modified_at"],
      modified_by: json["modified_by"],
      comment: json["comment"],
      routing: json["routing"],
      tags: tags
    }
  end
end
