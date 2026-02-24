defmodule Nameshield.DNS.Schemas.DnssecKey do
  @moduledoc """
  Represents a DNSSEC key in the Nameshield DNS API.
  """

  @type t :: %__MODULE__{
          id: integer() | nil,
          domain: String.t() | nil,
          keytag: integer() | nil,
          flags: integer() | nil,
          algorithm: integer() | nil,
          digest: String.t() | nil,
          digest_type: integer() | nil,
          public_key: String.t() | nil,
          status: String.t() | nil,
          created_at: String.t() | nil,
          published_at: String.t() | nil,
          deleted_at: String.t() | nil,
          unpublished_at: String.t() | nil
        }

  defstruct [
    :id,
    :domain,
    :keytag,
    :flags,
    :algorithm,
    :digest,
    :digest_type,
    :public_key,
    :status,
    :created_at,
    :published_at,
    :deleted_at,
    :unpublished_at
  ]

  @doc false
  def from_json(json) when is_map(json) do
    %__MODULE__{
      id: json["id"],
      domain: json["domain"],
      keytag: json["keytag"],
      flags: json["flags"],
      algorithm: json["algorithm"],
      digest: json["digest"],
      digest_type: json["digest_type"],
      public_key: json["public_key"],
      status: json["status"],
      created_at: json["created_at"],
      published_at: json["published_at"],
      deleted_at: json["deleted_at"],
      unpublished_at: json["unpublished_at"]
    }
  end
end
