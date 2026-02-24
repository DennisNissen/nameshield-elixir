defmodule Nameshield.Domains.Contacts do
  @moduledoc """
  Contact management for the Nameshield Domains API.

  Contacts are referenced by their handle (e.g. `"NSINT-1234"`) and are used
  as owner, admin, or tech contacts on domain registrations.
  """

  alias Nameshield.Client
  alias Nameshield.Domains.Schemas.Contact

  @base_path "/registrar/v1/contacts"

  @doc """
  Creates a new contact.

  ## Required params

    * `extension` - Domain extension in punycode (e.g. `"com"`, `"fr"`)
    * `type` - Contact type: `"owner"`, `"admin"`, or `"tech"`
    * `address` - Street address
    * `postal_code` - Postal code
    * `city` - City name
    * `country` - ISO 3166-1 country code
    * `email` - Email address

  ## Optional params

    * `first_name` - Required for natural persons
    * `last_name` - Required for natural persons
    * `organization` - Required for corporate/association entities
    * `state` - State or province
    * `phone` - Phone in international format (e.g. `"+33 123456789"`)
    * `fax` - Fax in international format
    * `customer_id` - Customer/subsidiary identifier
    * `juridic` - `"p"` (person), `"m"` (corporate), `"a"` (association)
    * `addons` - Extension-specific parameters

  ## Example

      Nameshield.Domains.Contacts.create(client, %{
        extension: "fr",
        type: "owner",
        juridic: "p",
        last_name: "Doe",
        first_name: "John",
        address: "12 rue du champ",
        postal_code: "49000",
        city: "Angers",
        country: "FR",
        email: "j.doe@company.com",
        phone: "+33 123456789"
      })
  """
  @spec create(Client.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def create(%Client{} = client, params) when is_map(params) do
    body = to_api_params(params)
    Client.post(client, @base_path, body)
  end

  @doc """
  Retrieves contact information by handle.

  ## Example

      {:ok, contact} = Nameshield.Domains.Contacts.get(client, "NSINT-1234")
      contact.email  #=> "j.doe@company.com"
  """
  @spec get(Client.t(), String.t()) :: {:ok, Contact.t() | [Contact.t()]} | {:error, Nameshield.Error.t()}
  def get(%Client{} = client, handle) when is_binary(handle) do
    Client.get(client, "#{@base_path}/#{handle}", schema: Contact)
  end

  @doc """
  Updates an existing contact.

  Only fields that need to be changed should be included.

  ## Example

      Nameshield.Domains.Contacts.update(client, "NSINT-1234", %{
        email: "new.email@company.com",
        phone: "+33 987654321"
      })
  """
  @spec update(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Nameshield.Error.t()}
  def update(%Client{} = client, handle, params) when is_binary(handle) and is_map(params) do
    body = to_api_params(params)
    Client.put(client, "#{@base_path}/#{handle}", body)
  end

  # Converts Elixir-style snake_case keys to the API's camelCase keys.
  defp to_api_params(params) do
    key_mapping = %{
      last_name: "lastName",
      first_name: "firstName",
      organization: "organization",
      address: "address",
      postal_code: "postalCode",
      city: "city",
      state: "state",
      country: "country",
      phone: "phone",
      fax: "fax",
      email: "email",
      customer_id: "customerId",
      juridic: "juridic",
      type: "type",
      extension: "extension",
      addons: "addons"
    }

    params
    |> Enum.reduce(%{}, fn {key, value}, acc ->
      api_key = Map.get(key_mapping, key, to_string(key))
      Map.put(acc, api_key, value)
    end)
  end
end
