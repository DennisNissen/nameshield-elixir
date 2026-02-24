defmodule Nameshield.Domains.Schemas.Nameserver do
  @moduledoc """
  Represents a DNS nameserver entry.
  """

  @type t :: %__MODULE__{
          name: String.t(),
          primary: boolean() | nil,
          hidden: boolean() | nil,
          synchronized: boolean() | nil
        }

  defstruct [:name, :primary, :hidden, :synchronized]

  @doc false
  def from_json(json) when is_map(json) do
    %__MODULE__{
      name: json["name"],
      primary: json["primary"],
      hidden: json["hidden"],
      synchronized: json["synchronized"]
    }
  end

  @doc false
  def to_json(%__MODULE__{} = ns) do
    %{name: ns.name}
    |> put_if(:primary, ns.primary)
    |> put_if(:hidden, ns.hidden)
    |> put_if(:synchronized, ns.synchronized)
  end

  def to_json(map) when is_map(map), do: map

  defp put_if(map, _key, nil), do: map
  defp put_if(map, key, value), do: Map.put(map, key, value)
end
