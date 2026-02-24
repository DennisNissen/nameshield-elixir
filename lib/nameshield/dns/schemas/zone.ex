defmodule Nameshield.DNS.Schemas.Zone do
  @moduledoc """
  Represents a DNS zone in the Nameshield DNS API.
  """

  alias Nameshield.Domains.Schemas.Nameserver

  @type t :: %__MODULE__{
          id: integer() | nil,
          customer_id: integer() | nil,
          name: String.t() | nil,
          parent_zone: String.t() | nil,
          status: String.t() | nil,
          dnssec_status: String.t() | nil,
          strategic: boolean() | nil,
          dns_hosting_only: boolean() | nil,
          managed_primary_dns: boolean() | nil,
          nameservers: [Nameserver.t()] | nil
        }

  defstruct [
    :id,
    :customer_id,
    :name,
    :parent_zone,
    :status,
    :dnssec_status,
    :strategic,
    :dns_hosting_only,
    :managed_primary_dns,
    :nameservers
  ]

  @doc false
  def from_json(json) when is_map(json) do
    nameservers =
      case json["nameservers"] do
        list when is_list(list) -> Enum.map(list, &Nameserver.from_json/1)
        _ -> nil
      end

    %__MODULE__{
      id: json["id"],
      customer_id: json["customer_id"],
      name: json["name"],
      parent_zone: json["parent_zone"],
      status: json["status"],
      dnssec_status: json["dnssec_status"],
      strategic: json["strategic"],
      dns_hosting_only: json["dns_hosting_only"],
      managed_primary_dns: json["managed_primary_dns"],
      nameservers: nameservers
    }
  end
end
