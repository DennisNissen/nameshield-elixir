> **Built with Claude Code** — This entire library (code, tests, and documentation) was generated through AI-assisted development using [Claude](https://claude.ai) by Anthropic. See [AI-Assisted Development](#ai-assisted-development) for details.

# Nameshield

Elixir client for the [Nameshield API](https://docs.nameshield.net/).

Currently supports the **Domain Names API** (domains, contacts, gluerecords, poll messages).

## Installation

Add `nameshield` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:nameshield, git: "https://github.com/DennisNissen/nameshield-elixir.git", tag: "1.0.0"}
  ]
end
```

## Usage

```elixir
# Create a client
client = Nameshield.client(token: "your-bearer-token")

# Use the OTE (test) environment
client = Nameshield.client(token: "your-token", environment: :ote)
```

### Domains

```elixir
# Check availability
{:ok, check} = Nameshield.Domains.check(client, "example.com")
check.available  #=> true

# Search your portfolio
{:ok, domains} = Nameshield.Domains.search(client, domain_searched: "example")

# Get domain details
{:ok, domain} = Nameshield.Domains.get(client, "example.com")

# Register a domain
{:ok, _} = Nameshield.Domains.create(client, %{
  domain: "example.com",
  period: 1,
  owner: "NSINT-1234",
  nameservers: [
    %{name: "ns1.example.com", primary: true},
    %{name: "ns2.example.com"}
  ]
})

# Transfer a domain
{:ok, _} = Nameshield.Domains.transfer(client, %{
  domain: "example.com",
  auth_info: "AUTH-CODE"
})

# Renew a domain
{:ok, _} = Nameshield.Domains.renew(client, "example.com", %{
  expiry_date: "2025-12-31",
  period: 1
})

# Restore a deleted domain
{:ok, _} = Nameshield.Domains.restore(client, "example.com")

# Delete a domain
{:ok, _} = Nameshield.Domains.delete(client, "example.com")
```

### Contacts

```elixir
# Create a contact
{:ok, result} = Nameshield.Domains.Contacts.create(client, %{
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

# Get contact info
{:ok, contacts} = Nameshield.Domains.Contacts.get(client, "NSINT-1234")

# Update a contact
{:ok, _} = Nameshield.Domains.Contacts.update(client, "NSINT-1234", %{
  email: "new@company.com"
})
```

### Gluerecords

```elixir
# List gluerecords
{:ok, records} = Nameshield.Domains.Gluerecords.list(client, "example.com")

# Create a gluerecord
{:ok, _} = Nameshield.Domains.Gluerecords.create(client, "example.com", %{
  name: "ns1.example.com",
  ipv4: ["192.0.2.1"]
})

# Update a gluerecord
{:ok, _} = Nameshield.Domains.Gluerecords.update(client, "example.com", "ns1.example.com", %{
  ipv4: ["192.0.2.2"]
})

# Delete a gluerecord
{:ok, _} = Nameshield.Domains.Gluerecords.delete(client, "example.com", "ns1.example.com")
```

### Poll Messages

```elixir
# List pending messages
{:ok, messages} = Nameshield.Domains.Poll.list(client)

# Acknowledge a message
:ok = Nameshield.Domains.Poll.delete(client, message_id)
```

## Configuration

You can set defaults via application config:

```elixir
config :nameshield,
  token: "your-bearer-token",
  environment: :production  # or :ote
```

Or pass everything when creating the client:

```elixir
Nameshield.client(
  token: "your-token",
  base_url: "https://custom-url.example.com",
  req_options: [receive_timeout: 60_000]
)
```

## License

MIT — see [LICENSE](LICENSE) for details.
