# regex-helper Usage Examples

## Basic Usage

Get a regex for matching email addresses:

```bash
$ ./run.sh "match an email address"
Pattern: email
Regex:   [a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}
Explain: Matches an email address (local@domain.tld)

Examples:
  user@example.com -> MATCH
  first.last+tag@sub.domain.org -> MATCH
```

## Finding URLs

```bash
$ ./run.sh "find a URL"
Pattern: url
Regex:   https?://[a-zA-Z0-9\-._~:/?#\[\]@!$&'()*+,;=%]+
Explain: Matches an HTTP or HTTPS URL

Examples:
  https://example.com -> MATCH
  http://sub.domain.org/path?q=1&r=2 -> MATCH
```

## Testing Against a String

Test if a string matches the found pattern:

```bash
$ ./run.sh "email" --test="user@example.com"
Pattern: email
Regex:   [a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}
Explain: Matches an email address (local@domain.tld)

Examples:
  user@example.com -> MATCH
  first.last+tag@sub.domain.org -> MATCH

Test: "user@example.com" -> MATCH (matched: "user@example.com")
```

Non-matching test (exit code 1):

```bash
$ ./run.sh "email" --test="not-an-email"
Pattern: email
...
Test: "not-an-email" -> NO MATCH
```

## JSON Output

```bash
$ ./run.sh "IP address" --format=json
{
  "name": "ipv4",
  "regex": "(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)",
  "explanation": "Matches an IPv4 address (0.0.0.0 to 255.255.255.255)",
  "examples": ["192.168.1.1", "10.0.0.255", "0.0.0.0"]
}
```

## Listing All Patterns

```bash
$ ./run.sh --list
Available patterns:

  email                Matches an email address (local@domain.tld)
  url                  Matches an HTTP or HTTPS URL
  ipv4                 Matches an IPv4 address (0.0.0.0 to 255.255.255.255)
  phone_us             Matches a US phone number in various formats
  date_mmddyyyy        Matches a date in MM/DD/YYYY format
  date_iso             Matches a date in YYYY-MM-DD (ISO 8601) format
  time                 Matches a time in HH:MM:SS (24-hour) format
  hex_color            Matches a hex color code (#RGB or #RRGGBB)
  mac_address          Matches a MAC address (colon or hyphen separated)
  credit_card          Matches a credit card number (13-19 digits, with optional spaces/dashes)
  ssn                  Matches a US Social Security Number (XXX-XX-XXXX)
  zip_code             Matches a US ZIP code (5 digits, optional +4)
  username             Matches a username (starts with letter, 3-32 chars, alphanumeric + underscore)
  password_strong      Validates a strong password (min 8 chars, at least one upper, one lower, one digit)
  html_tag             Matches an HTML/XML tag (opening, closing, or self-contained)
  integer              Matches an integer (positive or negative whole number)
  float                Matches a floating point number (e.g. 3.14, -0.5)
  unix_path            Matches a Unix-style absolute file path
  uuid                 Matches a UUID/GUID (xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx)
  domain               Matches a domain name (e.g. example.com, sub.domain.org)
```

## When No Pattern Matches

```bash
$ ./run.sh "quantum flux capacitor"
No matching pattern found for: "quantum flux capacitor"

Try --list to see all available patterns.
```

## Common Natural Language Queries

These all work:

- `"email"` or `"match an email address"` or `"e-mail"`
- `"URL"` or `"web address"` or `"link"` or `"http"`
- `"IP address"` or `"IPv4"` or `"network address"`
- `"phone number"` or `"US phone"` or `"telephone"`
- `"date MM/DD/YYYY"` or `"date in YYYY-MM-DD format"` or `"ISO date"`
- `"hex color"` or `"CSS color"` or `"#RGB"`
- `"UUID"` or `"GUID"` or `"unique identifier"`
