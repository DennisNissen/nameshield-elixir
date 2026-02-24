# Nameshield Elixir API Client - Implementation Plan

## Project Overview

An Elixir API client library for the Nameshield API, covering the Domain Names API (v2 for domains, v1 for contacts) and the DNS API (v4). The library is designed to be extensible so that additional Nameshield APIs (Certificates, CTI, Events, Tokens, Users) can be added later.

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

### Endpoints to implement (DNS API v4)

**Zones**

| # | Method | Path | Description |
|---|--------|------|-------------|
| 1 | GET | `/dns/v4/zones` | List zones |
| 2 | POST | `/dns/v4/zones` | Create zone |
| 3 | GET | `/dns/v4/zones/{zonename}` | Export zone (BIND or JSON) |
| 4 | PUT | `/dns/v4/zones/{zonename}` | Update zone |
| 5 | DELETE | `/dns/v4/zones/{zonename}` | Delete zone |
| 6 | GET | `/dns/v4/zones/export` | Export multiple zones |
| 7 | PUT | `/dns/v4/zones/{zonename}/import` | Import zone (BIND or JSON) |
| 8 | POST | `/dns/v4/zones/{zonename}/cancel` | Cancel zone modifications |
| 9 | POST | `/dns/v4/zones/{zonename}/validate` | Validate zone modifications |

**Records**

| # | Method | Path | Description |
|---|--------|------|-------------|
| 10 | GET | `/dns/v4/zones/{zonename}/records` | List DNS records for a zone |
| 11 | POST | `/dns/v4/zones/{zonename}/records` | Create a DNS record |
| 12 | PUT | `/dns/v4/zones/{zonename}/records/{id}` | Update a DNS record |
| 13 | DELETE | `/dns/v4/zones/{zonename}/records/{id}` | Delete a DNS record |
| 14 | GET | `/dns/v4/zones/records` | List all zones' records |
| 15 | PUT | `/dns/v4/zones/{zonename}/soa` | Update zone SOA |

**DNSSEC**

| # | Method | Path | Description |
|---|--------|------|-------------|
| 16 | POST | `/dns/v4/zones/{zonename}/dnssec/secure` | Enable DNSSEC |
| 17 | POST | `/dns/v4/zones/{zonename}/dnssec/unsecure` | Disable DNSSEC |
| 18 | GET | `/dns/v4/dnssec/keys` | List all DNSSEC keys |
| 19 | GET | `/dns/v4/zones/{zonename}/dnssec/keys` | List DNSSEC keys for a zone |
| 20 | POST | `/dns/v4/zones/{zonename}/dnssec/keys` | Publish a DNSSEC key |
| 21 | GET | `/dns/v4/zones/{zonename}/dnssec/keys/{id}` | Get DNSSEC key details |
| 22 | DELETE | `/dns/v4/zones/{zonename}/dnssec/keys/{id}` | Unpublish a DNSSEC key |

## Architecture

```
lib/
├── nameshield.ex                          # Main public API & config
├── nameshield/
│   ├── client.ex                          # HTTP client (Req-based)
│   ├── config.ex                          # Configuration handling
│   ├── error.ex                           # Error structs
│   ├── response.ex                        # Response parsing
│   ├── domains/                           # Domain Names API
│   │   ├── contacts.ex                    # Contact endpoints
│   │   ├── domains.ex                     # Domain endpoints
│   │   ├── gluerecords.ex                 # Gluerecord endpoints
│   │   ├── poll.ex                        # Poll endpoints
│   │   └── schemas/                       # Data structures
│   │       ├── contact.ex                 # Contact schema
│   │       ├── domain.ex                  # Domain schema
│   │       ├── domain_check.ex            # DomainCheck schema
│   │       ├── nameserver.ex              # Nameserver schema (shared with DNS)
│   │       ├── gluerecord.ex              # Gluerecord schema
│   │       └── poll_message.ex            # PollMessage schema
│   └── dns/                               # DNS API (v4)
│       ├── zones.ex                       # Zone endpoints
│       ├── records.ex                     # Record endpoints
│       ├── dnssec.ex                      # DNSSEC endpoints
│       └── schemas/                       # Data structures
│           ├── zone.ex                    # Zone schema
│           ├── record.ex                  # Record schema
│           ├── tag.ex                     # Tag schema
│           └── dnssec_key.ex              # DnssecKey schema
test/
├── test_helper.exs
├── nameshield_test.exs                    # Main module tests
├── nameshield/
│   ├── client_test.exs                    # HTTP client tests
│   ├── response_test.exs                  # Response parsing tests
│   ├── error_test.exs                     # Error struct tests
│   ├── domains/
│   │   ├── contacts_test.exs
│   │   ├── domains_test.exs
│   │   ├── gluerecords_test.exs
│   │   ├── poll_test.exs
│   │   └── schemas/                       # Schema unit tests
│   │       ├── contact_test.exs
│   │       ├── domain_test.exs
│   │       ├── domain_check_test.exs
│   │       ├── gluerecord_test.exs
│   │       ├── nameserver_test.exs
│   │       └── poll_message_test.exs
│   └── dns/
│       ├── zones_test.exs                 # Zone endpoint tests
│       ├── records_test.exs               # Record endpoint tests
│       ├── dnssec_test.exs                # DNSSEC endpoint tests
│       └── schemas/                       # Schema unit tests
│           ├── zone_test.exs
│           ├── record_test.exs
│           ├── tag_test.exs
│           └── dnssec_key_test.exs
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

### DNS Usage Example

```elixir
client = Nameshield.client(token: "my-bearer-token")

# List zones
{:ok, zones} = Nameshield.DNS.Zones.list(client, name: "example.*")

# Get/export a zone
{:ok, zone} = Nameshield.DNS.Zones.get(client, "example.com")

# Create a zone
{:ok, _} = Nameshield.DNS.Zones.create(client, %{
  name: "example.com",
  nameservers: [
    %{name: "ns1.dns-provider.com", primary: true},
    %{name: "ns2.dns-provider.com"}
  ]
})

# Update SOA
{:ok, _} = Nameshield.DNS.Zones.update_soa(client, "example.com", %{
  ttl: 3600,
  soa: %{email: "admin@example.com", refresh: 3600, retry: 3600}
})

# Import zone records
{:ok, _} = Nameshield.DNS.Zones.import(client, "example.com", %{
  ttl: 3600,
  records: [
    %{name: "www", type: "A", data: "1.2.3.4", ttl: 300},
    %{name: "@", type: "MX", data: "10 mail.example.com", ttl: 3600}
  ]
})

# Validate pending changes
{:ok, _} = Nameshield.DNS.Zones.validate(client, "example.com")

# List DNS records for a zone (paginated)
{:ok, %{total: total, results: records}} =
  Nameshield.DNS.Records.list(client, "example.com", type: "A")

# Create a DNS record with tags
{:ok, record} = Nameshield.DNS.Records.create(client, "example.com", %{
  name: "www",
  type: "A",
  data: "1.2.3.4",
  ttl: 300,
  comment: "Web server",
  tags: [%{tag: "env", value: "production"}]
})

# Update a DNS record
{:ok, _} = Nameshield.DNS.Records.update(client, "example.com", record.id, %{
  data: "5.6.7.8"
})

# Enable DNSSEC
{:ok, _} = Nameshield.DNS.DNSSEC.secure(client, "example.com")

# Publish a DNSSEC key
{:ok, key} = Nameshield.DNS.DNSSEC.publish_key(client, "example.com", %{
  public_key: "base64encodedkey==",
  algorithm: 13,
  digest_type: 2
})

# List DNSSEC keys
{:ok, %{results: keys}} = Nameshield.DNS.DNSSEC.list_keys(client, domain: "example.com")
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

### WP7: DNS schemas
- `Nameshield.DNS.Schemas.Zone` — Zone struct with `from_json/1` (reuses `Domains.Schemas.Nameserver`)
- `Nameshield.DNS.Schemas.Record` — Record struct with `from_json/1` (nests Tag structs)
- `Nameshield.DNS.Schemas.Tag` — Tag struct with `from_json/1` and `to_json/1`
- `Nameshield.DNS.Schemas.DnssecKey` — DnssecKey struct with `from_json/1`
- Schema unit tests for all four structs

### WP8: DNS Zones API
- `Nameshield.DNS.Zones` — 10 operations:
  - `list/2` — list zones with filtering (name, status, dnssec_status, etc.)
  - `create/2` — create zone with optional nameservers
  - `get/3` — export single zone (JSON format)
  - `update/3` — update zone nameservers/customer
  - `delete/2` — delete zone
  - `update_soa/3` — update zone default TTL and SOA record
  - `import/4` — replace zone content with records (JSON format)
  - `export/2` — export multiple zones
  - `validate/3` — validate pending zone modifications
  - `cancel/3` — cancel pending zone modifications
- Tests with mocked HTTP responses for all operations

### WP9: DNS Records API
- `Nameshield.DNS.Records` — 5 operations:
  - `list/3` — list records for a zone (paginated, with filtering)
  - `list_all/2` — list records across all zones (paginated, with filtering)
  - `create/3` — create record with optional tags and routing policy
  - `update/4` — update record by ID
  - `delete/3` — delete record by ID
- Supports tag serialization (struct or map input)
- Supports routing policy (weighted routing)
- Tests with mocked HTTP responses

### WP10: DNS DNSSEC API
- `Nameshield.DNS.DNSSEC` — 7 operations:
  - `secure/2` — enable DNSSEC for a zone
  - `unsecure/2` — disable DNSSEC for a zone
  - `list_keys/2` — list all DNSSEC keys (paginated, with filtering)
  - `list_zone_keys/3` — list DNSSEC keys for a specific zone
  - `publish_key/3` — publish a DNSSEC key (params sent as query string)
  - `get_key/3` — get DNSSEC key details
  - `unpublish_key/3` — unpublish/delete a DNSSEC key
- Tests with mocked HTTP responses
