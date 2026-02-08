#!/usr/bin/env bash
set -euo pipefail

# run.sh — Generate regex patterns from common descriptions
# Usage: ./run.sh [OPTIONS] "description"

if [[ "${1:-}" == "--help" ]]; then
  echo "Usage: run.sh [OPTIONS] DESCRIPTION"
  echo ""
  echo "Generate regex patterns from plain English descriptions."
  echo ""
  echo "Options:"
  echo "  --demo        Show built-in demonstration"
  echo "  --test TEXT    Test the generated regex against sample text"
  echo "  --flavor pcre|posix|js  Regex flavor (default: pcre)"
  echo "  --help         Show this help"
  exit 0
fi

FLAVOR="pcre"
TEST_TEXT=""

if [[ "${1:-}" == "--demo" ]]; then
  echo "=== regex-helper demo ==="
  echo ""
  descriptions=(
    "email address"
    "URL"
    "date in MM/DD/YYYY format"
    "IPv4 address"
    "phone number (US)"
    "hex color code"
    "semantic version"
  )
  for desc in "${descriptions[@]}"; do
    result=$("$0" "$desc" 2>/dev/null || true)
    printf "  %-30s -> %s\n" "\"$desc\"" "$result"
  done
  echo ""
  echo "Usage: ./scripts/run.sh \"email address\""
  exit 0
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --flavor) FLAVOR="$2"; shift 2 ;;
    --test) TEST_TEXT="$2"; shift 2 ;;
    --demo) exec "$0" --demo ;;
    --help) exec "$0" --help ;;
    -*) echo "Error: unknown option: $1" >&2; exit 2 ;;
    *)
      if [[ -z "${DESC:-}" ]]; then
        DESC="$1"; shift
      else
        DESC="$DESC $1"; shift
      fi
      ;;
  esac
done

if [[ -z "${DESC:-}" ]]; then
  echo "Error: description required" >&2
  echo "Usage: run.sh DESCRIPTION" >&2
  exit 2
fi

# Normalize description
desc_lower=$(echo "$DESC" | tr '[:upper:]' '[:lower:]' | sed 's/[[:space:]]*$//')

# Pattern database
regex=""
explanation=""

case "$desc_lower" in
  *email*address* | *email* )
    regex='[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'
    explanation="Matches standard email addresses"
    ;;
  *url* | *web*address* | *link* )
    regex='https?://[^\s<>\"'"'"']+[^\s<>\"'"'"'.,;:!?\)]'
    explanation="Matches HTTP/HTTPS URLs"
    ;;
  *date*mm*dd*yyyy* | *date*mm/dd/yyyy* )
    regex='(0[1-9]|1[0-2])/(0[1-9]|[12][0-9]|3[01])/[0-9]{4}'
    explanation="Matches dates in MM/DD/YYYY format"
    ;;
  *date*yyyy*mm*dd* | *iso*date* )
    regex='[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])'
    explanation="Matches dates in YYYY-MM-DD (ISO 8601) format"
    ;;
  *date*dd*mm*yyyy* )
    regex='(0[1-9]|[12][0-9]|3[01])/(0[1-9]|1[0-2])/[0-9]{4}'
    explanation="Matches dates in DD/MM/YYYY format"
    ;;
  *ipv4*address* | *ip*address* | *ipv4* )
    regex='(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)'
    explanation="Matches IPv4 addresses (0.0.0.0 to 255.255.255.255)"
    ;;
  *ipv6* )
    regex='([0-9a-fA-F]{1,4}:){7}[0-9a-fA-F]{1,4}'
    explanation="Matches full IPv6 addresses"
    ;;
  *phone*us* | *phone*number* | *phone* )
    regex='(\+?1[-.\s]?)?\(?[0-9]{3}\)?[-.\s]?[0-9]{3}[-.\s]?[0-9]{4}'
    explanation="Matches US phone numbers in common formats"
    ;;
  *hex*color* | *color*hex* | *hex*code* )
    regex='#?([0-9a-fA-F]{3}){1,2}'
    explanation="Matches hex color codes (#FFF or #FFFFFF)"
    ;;
  *semver* | *semantic*version* | *version*number* )
    regex='v?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[a-zA-Z0-9.]+)?(\+[a-zA-Z0-9.]+)?'
    explanation="Matches semantic version numbers (e.g., 1.2.3, v2.0.0-beta)"
    ;;
  *uuid* | *guid* )
    regex='[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'
    explanation="Matches UUIDs/GUIDs"
    ;;
  *credit*card* )
    regex='[0-9]{4}[-\s]?[0-9]{4}[-\s]?[0-9]{4}[-\s]?[0-9]{4}'
    explanation="Matches 16-digit credit card numbers"
    ;;
  *zip*code* | *postal*code* )
    regex='[0-9]{5}(-[0-9]{4})?'
    explanation="Matches US ZIP codes (12345 or 12345-6789)"
    ;;
  *mac*address* )
    regex='([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}'
    explanation="Matches MAC addresses (XX:XX:XX:XX:XX:XX)"
    ;;
  *integer* | *whole*number* )
    regex='-?[0-9]+'
    explanation="Matches integers (positive and negative)"
    ;;
  *decimal* | *float* | *floating*point* )
    regex='-?[0-9]+(\.[0-9]+)?'
    explanation="Matches decimal/floating point numbers"
    ;;
  *slug* | *url*slug* )
    regex='[a-z0-9]+(-[a-z0-9]+)*'
    explanation="Matches URL slugs (lowercase-with-hyphens)"
    ;;
  *hashtag* )
    regex='#[a-zA-Z0-9_]+'
    explanation="Matches hashtags"
    ;;
  *mention* | *@*mention* | *username* )
    regex='@[a-zA-Z0-9_]+'
    explanation="Matches @mentions"
    ;;
  *json*key* | *json*string* )
    regex='"[^"\\]*(\\.[^"\\]*)*"'
    explanation="Matches JSON strings (double-quoted with escapes)"
    ;;
  *html*tag* | *xml*tag* )
    regex='</?[a-zA-Z][a-zA-Z0-9]*[^>]*>'
    explanation="Matches HTML/XML tags"
    ;;
  *blank*line* | *empty*line* )
    regex='^\s*$'
    explanation="Matches blank/empty lines"
    ;;
  *word* )
    regex='\b[a-zA-Z]+\b'
    explanation="Matches whole words (alphabetic)"
    ;;
  * )
    echo "Error: no matching pattern for '$DESC'" >&2
    echo "Try: email, URL, date, IP address, phone, hex color, semver, UUID, etc." >&2
    exit 1
    ;;
esac

# Adapt for POSIX if needed
if [[ "$FLAVOR" == "posix" ]]; then
  regex=$(echo "$regex" | sed 's/\\d/[0-9]/g; s/\\s/[[:space:]]/g; s/\\b//g; s/\\w/[a-zA-Z0-9_]/g')
fi

echo "$regex"

# If test text provided, run it
if [[ -n "$TEST_TEXT" ]]; then
  echo ""
  echo "Testing against: $TEST_TEXT"
  matches=$(echo "$TEST_TEXT" | grep -oE "$regex" 2>/dev/null || true)
  if [[ -n "$matches" ]]; then
    echo "Matches:"
    echo "$matches" | while read -r m; do echo "  $m"; done
  else
    echo "No matches found."
  fi
fi
