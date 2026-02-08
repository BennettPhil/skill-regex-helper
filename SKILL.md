---
name: regex-helper
description: Generate regex patterns from plain English descriptions like 'email address' or 'date in MM/DD/YYYY format'.
version: 0.1.0
license: Apache-2.0
---

# regex-helper

Generate regex patterns from plain English descriptions.

## Try It Now

```bash
./scripts/run.sh --demo
```

Output:

```
=== regex-helper demo ===

  "email address"                -> [a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}
  "URL"                          -> https?://[^\s<>"']+[^\s<>"'.,;:!?\)]
  "date in MM/DD/YYYY format"    -> (0[1-9]|1[0-2])/(0[1-9]|[12][0-9]|3[01])/[0-9]{4}
  "IPv4 address"                 -> (25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(...){3}
  "phone number (US)"            -> (\+?1[-.\s]?)?\(?[0-9]{3}\)?[-.\s]?[0-9]{3}[-.\s]?[0-9]{4}
  "hex color code"               -> #?([0-9a-fA-F]{3}){1,2}
  "semantic version"             -> v?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)...
```

## Real Usage

Describe what you want to match:

```bash
./scripts/run.sh "email address"
# -> [a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}
```

Test a regex against sample text:

```bash
./scripts/run.sh "email address" --test "Contact us at hello@example.com or support@test.org"
# Matches:
#   hello@example.com
#   support@test.org
```

Get POSIX-compatible regex:

```bash
./scripts/run.sh "phone number" --flavor posix
```

## All Options

| Flag | Default | Description |
|------|---------|-------------|
| DESCRIPTION | (required) | Plain English description of what to match |
| --test TEXT | - | Test the regex against sample text |
| --flavor | pcre | Regex flavor: pcre, posix, js |
| --demo | - | Run built-in demonstration |
| --help | - | Show usage |

## How It Works

Maps common natural language descriptions to curated, tested regex patterns. Supports 20+ pattern types including emails, URLs, dates, IPs, phone numbers, UUIDs, semantic versions, and more. Patterns are optimized for accuracy over permissiveness.
