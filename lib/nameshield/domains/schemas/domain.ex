defmodule Nameshield.Domains.Schemas.Domain do
  @moduledoc """
  Represents a domain name in the Nameshield portfolio.
  """

  alias Nameshield.Domains.Schemas.Nameserver

  @type t :: %__MODULE__{
          domain: String.t() | nil,
          unicode: String.t() | nil,
          customer_id: integer() | nil,
          command_date: String.t() | nil,
          nic_creation_date: String.t() | nil,
          creation_date: String.t() | nil,
          abandon_date: String.t() | nil,
          expiration_date: String.t() | nil,
          expiration_date_to_renew: String.t() | nil,
          action: String.t() | nil,
          active_modif: boolean() | nil,
          status: String.t() | nil,
          status_list: [String.t()] | nil,
          nameservers: [Nameserver.t()] | nil,
          auth_info: String.t() | nil,
          owner: String.t() | nil,
          admin: String.t() | nil,
          tech: String.t() | nil,
          bastion: boolean() | nil,
          addons: map() | nil
        }

  defstruct [
    :domain,
    :unicode,
    :customer_id,
    :command_date,
    :nic_creation_date,
    :creation_date,
    :abandon_date,
    :expiration_date,
    :expiration_date_to_renew,
    :action,
    :active_modif,
    :status,
    :status_list,
    :nameservers,
    :auth_info,
    :owner,
    :admin,
    :tech,
    :bastion,
    :addons
  ]

  @doc false
  def from_json(json) when is_map(json) do
    nameservers =
      case json["nameservers"] do
        list when is_list(list) -> Enum.map(list, &Nameserver.from_json/1)
        _ -> nil
      end

    %__MODULE__{
      domain: json["domain"],
      unicode: json["unicode"],
      customer_id: json["customerId"],
      command_date: json["commandDate"],
      nic_creation_date: json["nicCreationDate"],
      creation_date: json["creationDate"],
      abandon_date: json["abandonDate"],
      expiration_date: json["expirationDate"],
      expiration_date_to_renew: json["expirationDateToRenew"],
      action: json["action"],
      active_modif: json["activeModif"],
      status: json["status"],
      status_list: json["statusList"],
      nameservers: nameservers,
      auth_info: json["authInfo"],
      owner: json["owner"],
      admin: json["admin"],
      tech: json["tech"],
      bastion: json["bastion"],
      addons: json["addons"]
    }
  end
end
