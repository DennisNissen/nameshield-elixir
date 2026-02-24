defmodule Nameshield.Domains.Schemas.Gluerecord do
  @moduledoc """
  Represents a DNS gluerecord (hostname with associated IP addresses).
  """

  @type t :: %__MODULE__{
          domain: String.t() | nil,
          name: String.t() | nil,
          ipv4: [String.t()] | nil,
          ipv6: [String.t()] | nil
        }

  defstruct [:domain, :name, :ipv4, :ipv6]

  @doc false
  def from_json(json) when is_map(json) do
    %__MODULE__{
      domain: json["domain"],
      name: json["name"],
      ipv4: json["ipv4"],
      ipv6: json["ipv6"]
    }
  end
end
