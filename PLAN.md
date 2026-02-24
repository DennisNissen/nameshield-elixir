# Nameshield Elixir API Client - Implementation Plan

## Project Overview

An Elixir API client library for the Nameshield API, starting with the Domain Names API (v2 for domains, v1 for contacts). The library is designed to be extensible so that additional Nameshield APIs (DNS, Certificates, CTI, Events, Tokens, Users) can be added later.

## API Summary

- **Production URL**: `https://api.nameshield.net`
- **OTE (Test) URL**: `https://ote-api.nameshield.net`
- **Auth**: Bearer token via `Authorization` header
- **Rate limit**: 600 requests per 5-minute window per token
- **Response format**: JSON with `message` + optional `data` field
- **Error format**: JSON with `errors` array containing `code`, `message`, `details`

### Endpoints to implement (Domain Names API)

| # | Method | Path | Description |
|---|--------|------|-------------|
| 1 | GET | `/registrar/v2/domains` | Search/list domains |
| 2 | POST | `/registrar/v2/domains` | Create/register domain |
| 3 | GET | `/registrar/v2/domains/{domain}` | Get domain info |
| 4 | PUT | `/registrar/v2/domains/{domain}` | Update domain |
| 5 | DELETE | `/registrar/v2/domains/{domain}` | Delete/abandon domain |
| 6 | POST | `/registrar/v2/domains/transfer` | Transfer domain |
| 7 | POST | `/registrar/v2/domains/{domain}/renew` | Renew domain |
| 8 | POST | `/registrar/v2/domains/{domain}/restore` | Restore domain |
| 9 | GET | `/registrar/v2/domains/{domain}/check` | Check availability |
| 10 | POST | `/registrar/v1/contacts` | Create contact |
| 11 | GET | `/registrar/v1/contacts/{handle}` | Get contact info |
| 12 | PUT | `/registrar/v1/contacts/{handle}` | Update contact |
| 13 | GET | `/registrar/v2/domains/{domain}/gluerecords` | List gluerecords |
| 14 | POST | `/registrar/v2/domains/{domain}/gluerecords` | Create gluerecord |
| 15 | GET | `/registrar/v2/domains/{domain}/gluerecords/{hostname}` | Get gluerecord |
| 16 | PUT | `/registrar/v2/domains/{domain}/gluerecords/{hostname}` | Update gluerecord |
| 17 | DELETE | `/registrar/v2/domains/{domain}/gluerecords/{hostname}` | Delete gluerecord |
| 18 | POST | `/registrar/v2/domains/{domain}/gluerecords/{hostname}/retry` | Retry gluerecord |
| 19 | GET | `/registrar/v2/poll` | Get poll messages |
| 20 | DELETE | `/registrar/v2/poll/{id}` | Delete poll message |

## Architecture

```
lib/
├── nameshield.ex                          # Main public API & config
├── nameshield/
│   ├── client.ex                          # HTTP client (Req-based)
│   ├── config.ex                          # Configuration handling
│   ├── error.ex                           # Error structs
│   ├── response.ex                        # Response parsing
│   └── domains/                           # Domain Names API
│       ├── contacts.ex                    # Contact endpoints
│       ├── domains.ex                     # Domain endpoints
│       ├── gluerecords.ex                 # Gluerecord endpoints
│       ├── poll.ex                        # Poll endpoints
│       └── schemas/                       # Data structures
│           ├── contact.ex                 # Contact schema
│           ├── domain.ex                  # Domain schema
│           ├── domain_check.ex            # DomainCheck schema
│           ├── nameserver.ex              # Nameserver schema
│           ├── gluerecord.ex              # Gluerecord schema
│           └── poll_message.ex            # PollMessage schema
test/
├── test_helper.exs
├── nameshield/
│   ├── client_test.exs                    # HTTP client tests
│   └── domains/
│       ├── contacts_test.exs
│       ├── domains_test.exs
│       ├── gluerecords_test.exs
│       └── poll_test.exs
```

### Design Decisions

1. **HTTP Client**: Use `Req` — modern, well-maintained, testable via `Req.Test`
2. **Configuration**: Client struct pattern (like `Stripe` or `ExAws`) — pass a `%Nameshield.Client{}` to each call. Fallback to application config.
3. **Response handling**: Return `{:ok, data}` / `{:error, error}` tuples
4. **Schemas**: Simple structs with `from_json/1` constructors for response parsing. No Ecto dependency.
5. **Extensibility**: Each API area (domains, dns, certs) gets its own namespace under `Nameshield.*`

### Usage Example

```elixir
# Configure client
client = Nameshield.client(token: "my-bearer-token")

# Or use OTE environment
client = Nameshield.client(token: "my-token", environment: :ote)

# Check domain availability
{:ok, check} = Nameshield.Domains.check(client, "example.com")
check.available  #=> true

# Search domains
{:ok, domains} = Nameshield.Domains.search(client, domain_searched: "example")

# Create a contact
{:ok, %{handle: "NSINT-1234"}} = Nameshield.Domains.Contacts.create(client, %{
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
```

## Work Packages (Commits)

### WP1: Project scaffold
- `mix new` project with proper metadata
- `mix.exs` with dependencies (`req`, `jason`)
- `.formatter.exs`, `.gitignore`
- Basic README with project description

### WP2: Core infrastructure
- `Nameshield` main module with `client/1`
- `Nameshield.Client` — HTTP client struct + request execution with Req
- `Nameshield.Config` — configuration handling (env, base URL, token)
- `Nameshield.Error` — error struct for API errors
- `Nameshield.Response` — response parsing (unwrap JSON envelope)
- Tests for client, config, response parsing

### WP3: Domain schemas
- `Nameshield.Domains.Schemas.Domain` — Domain struct
- `Nameshield.Domains.Schemas.DomainCheck` — DomainCheck struct
- `Nameshield.Domains.Schemas.Nameserver` — Nameserver struct
- `Nameshield.Domains.Schemas.Contact` — Contact struct
- `Nameshield.Domains.Schemas.Gluerecord` — Gluerecord struct
- `Nameshield.Domains.Schemas.PollMessage` — PollMessage struct

### WP4: Contacts API
- `Nameshield.Domains.Contacts` — create, get, update
- Tests with mocked HTTP responses

### WP5: Domains API
- `Nameshield.Domains` — search, create, get, update, delete, transfer, renew, restore, check
- Tests with mocked HTTP responses

### WP6: Gluerecords & Poll API
- `Nameshield.Domains.Gluerecords` — list, create, get, update, delete, retry
- `Nameshield.Domains.Poll` — get, delete
- Tests with mocked HTTP responses
