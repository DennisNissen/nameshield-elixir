defmodule Nameshield.Domains.Schemas.Contact do
  @moduledoc """
  Represents a domain contact (owner, admin, or tech).
  """

  @type t :: %__MODULE__{
          last_name: String.t() | nil,
          first_name: String.t() | nil,
          organization: String.t() | nil,
          address: String.t() | nil,
          postal_code: String.t() | nil,
          city: String.t() | nil,
          state: String.t() | nil,
          country: String.t() | nil,
          phone: String.t() | nil,
          fax: String.t() | nil,
          email: String.t() | nil,
          customer_id: integer() | nil,
          juridic: String.t() | nil,
          type: String.t() | nil,
          handle: String.t() | nil,
          modif_id: integer() | nil,
          modif_in_progress: boolean() | nil,
          addons: map() | nil
        }

  defstruct [
    :last_name,
    :first_name,
    :organization,
    :address,
    :postal_code,
    :city,
    :state,
    :country,
    :phone,
    :fax,
    :email,
    :customer_id,
    :juridic,
    :type,
    :handle,
    :modif_id,
    :modif_in_progress,
    :addons
  ]

  @doc false
  def from_json(json) when is_map(json) do
    %__MODULE__{
      last_name: json["lastName"],
      first_name: json["firstName"],
      organization: json["organization"],
      address: json["address"],
      postal_code: json["postalCode"],
      city: json["city"],
      state: json["state"],
      country: json["country"],
      phone: json["phone"],
      fax: json["fax"],
      email: json["email"],
      customer_id: json["customerId"],
      juridic: json["juridic"],
      type: json["type"],
      handle: json["handle"],
      modif_id: json["modifId"],
      modif_in_progress: json["modifInProgress"],
      addons: json["addons"]
    }
  end
end
