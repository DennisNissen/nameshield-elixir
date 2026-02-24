defmodule Nameshield.Domains.Schemas.DomainCheck do
  @moduledoc """
  Represents the result of a domain availability check.
  """

  @type t :: %__MODULE__{
          available: boolean(),
          dpml_exists: boolean() | nil,
          premium: boolean() | nil,
          trademark_exists: boolean() | nil,
          reserved: boolean() | nil,
          collision: boolean() | nil,
          launch_date: String.t() | nil
        }

  defstruct [
    :available,
    :dpml_exists,
    :premium,
    :trademark_exists,
    :reserved,
    :collision,
    :launch_date
  ]

  @doc false
  def from_json(json) when is_map(json) do
    %__MODULE__{
      available: json["available"],
      dpml_exists: json["dpmlExists"],
      premium: json["premium"],
      trademark_exists: json["trademarkExists"],
      reserved: json["reserved"],
      collision: json["collision"],
      launch_date: json["launchDate"]
    }
  end
end
