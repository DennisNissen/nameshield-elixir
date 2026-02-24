defmodule Nameshield.DNS.Schemas.Tag do
  @moduledoc """
  Represents a tag on a DNS record.
  """

  @type t :: %__MODULE__{
          tag: String.t() | nil,
          value: String.t() | nil
        }

  defstruct [:tag, :value]

  @doc false
  def from_json(json) when is_map(json) do
    %__MODULE__{
      tag: json["tag"],
      value: json["value"]
    }
  end

  @doc false
  def to_json(%__MODULE__{} = t) do
    %{tag: t.tag, value: t.value}
  end

  def to_json(map) when is_map(map), do: map
end
