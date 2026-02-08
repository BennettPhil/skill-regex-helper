#!/usr/bin/env python3
"""
regex-helper: Converts plain English descriptions into regex patterns.

Uses a built-in pattern library with fuzzy keyword matching to find
the best regex for a given description.
"""

import sys
import re
import json

# ---------------------------------------------------------------------------
# Pattern library: each entry has keywords, the regex, an explanation,
# and example strings that should match.
# ---------------------------------------------------------------------------

PATTERNS = [
    {
        "name": "email",
        "keywords": ["email", "mail", "e-mail"],
        "regex": r"[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}",
        "explanation": "Matches an email address (local@domain.tld)",
        "examples": ["user@example.com", "first.last+tag@sub.domain.org"],
    },
    {
        "name": "url",
        "keywords": ["url", "web", "link", "website", "http", "https", "uri"],
        "regex": r"https?://[a-zA-Z0-9\-._~:/?#\[\]@!$&'()*+,;=%]+",
        "explanation": "Matches an HTTP or HTTPS URL",
        "examples": ["https://example.com", "http://sub.domain.org/path?q=1&r=2"],
    },
    {
        "name": "ipv4",
        "keywords": ["ip", "ipv4", "internet", "protocol", "network"],
        "regex": r"(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)",
        "explanation": "Matches an IPv4 address (0.0.0.0 to 255.255.255.255)",
        "examples": ["192.168.1.1", "10.0.0.255", "0.0.0.0"],
    },
    {
        "name": "phone_us",
        "keywords": ["phone", "telephone", "call", "mobile", "cell"],
        "regex": r"(?:\+?1[-.\s]?)?(?:\(?\d{3}\)?[-.\s]?)?\d{3}[-.\s]?\d{4}",
        "explanation": "Matches a US phone number in various formats",
        "examples": ["(555) 123-4567", "+1-555-123-4567", "5551234567"],
    },
    {
        "name": "date_mmddyyyy",
        "keywords": ["date", "mm/dd", "month/day", "slash"],
        "regex": r"(?:0[1-9]|1[0-2])/(?:0[1-9]|[12][0-9]|3[01])/\d{4}",
        "explanation": "Matches a date in MM/DD/YYYY format",
        "examples": ["01/15/2024", "12/31/1999"],
    },
    {
        "name": "date_iso",
        "keywords": ["date", "iso", "yyyy-mm-dd", "dash", "hyphen"],
        "regex": r"\d{4}-(?:0[1-9]|1[0-2])-(?:0[1-9]|[12][0-9]|3[01])",
        "explanation": "Matches a date in YYYY-MM-DD (ISO 8601) format",
        "examples": ["2024-01-15", "1999-12-31"],
    },
    {
        "name": "time",
        "keywords": ["time", "hh", "mm", "ss", "hour", "minute", "second", "clock", "colon"],
        "regex": r"(?:[01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]",
        "explanation": "Matches a time in HH:MM:SS (24-hour) format",
        "examples": ["14:30:00", "23:59:59", "00:00:00"],
    },
    {
        "name": "hex_color",
        "keywords": ["hex", "color", "colour", "rgb", "rrggbb", "hash", "css"],
        "regex": r"#(?:[0-9a-fA-F]{3}){1,2}\b",
        "explanation": "Matches a hex color code (#RGB or #RRGGBB)",
        "examples": ["#fff", "#FF5733", "#a0b1c2"],
    },
    {
        "name": "mac_address",
        "keywords": ["mac", "hardware", "ethernet", "nic"],
        "regex": r"(?:[0-9a-fA-F]{2}[:\-]){5}[0-9a-fA-F]{2}",
        "explanation": "Matches a MAC address (colon or hyphen separated)",
        "examples": ["00:1A:2B:3C:4D:5E", "aa-bb-cc-dd-ee-ff"],
    },
    {
        "name": "credit_card",
        "keywords": ["credit", "card", "cc", "visa", "mastercard", "payment"],
        "regex": r"\b(?:\d[ \-]*?){13,19}\b",
        "explanation": "Matches a credit card number (13-19 digits, with optional spaces/dashes)",
        "examples": ["4111 1111 1111 1111", "5500-0000-0000-0004"],
    },
    {
        "name": "ssn",
        "keywords": ["social", "security", "ssn", "tax"],
        "regex": r"\b\d{3}-\d{2}-\d{4}\b",
        "explanation": "Matches a US Social Security Number (XXX-XX-XXXX)",
        "examples": ["123-45-6789", "000-12-3456"],
    },
    {
        "name": "zip_code",
        "keywords": ["zip", "postal", "zipcode"],
        "regex": r"\b\d{5}(?:-\d{4})?\b",
        "explanation": "Matches a US ZIP code (5 digits, optional +4)",
        "examples": ["90210", "12345-6789"],
    },
    {
        "name": "username",
        "keywords": ["username", "user", "login", "handle", "alphanumeric", "underscore"],
        "regex": r"\b[a-zA-Z][a-zA-Z0-9_]{2,31}\b",
        "explanation": "Matches a username (starts with letter, 3-32 chars, alphanumeric + underscore)",
        "examples": ["john_doe", "User123", "admin"],
    },
    {
        "name": "password_strong",
        "keywords": ["password", "strong", "secure", "upper", "lower", "digit"],
        "regex": r"^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).{8,}$",
        "explanation": "Validates a strong password (min 8 chars, at least one upper, one lower, one digit)",
        "examples": ["Passw0rd", "MyStr0ng1"],
    },
    {
        "name": "html_tag",
        "keywords": ["html", "tag", "element", "xml", "markup", "angle", "bracket"],
        "regex": r"</?[a-zA-Z][a-zA-Z0-9]*(?:\s[^>]*)?>",
        "explanation": "Matches an HTML/XML tag (opening, closing, or self-contained)",
        "examples": ['<div>', '</span>', '<img src="x.png" />'],
    },
    {
        "name": "integer",
        "keywords": ["integer", "int", "whole", "digit", "numeric"],
        "regex": r"-?\b\d+\b",
        "explanation": "Matches an integer (positive or negative whole number)",
        "examples": ["42", "-7", "0", "1000"],
    },
    {
        "name": "float",
        "keywords": ["float", "floating", "point", "decimal", "real"],
        "regex": r"-?\d+\.\d+",
        "explanation": "Matches a floating point number (e.g. 3.14, -0.5)",
        "examples": ["3.14", "-0.001", "100.0"],
    },
    {
        "name": "unix_path",
        "keywords": ["file", "path", "unix", "linux", "directory", "folder", "absolute"],
        "regex": r"/(?:[a-zA-Z0-9._\-]+/)*[a-zA-Z0-9._\-]+",
        "explanation": "Matches a Unix-style absolute file path",
        "examples": ["/usr/local/bin/python", "/home/user/.bashrc"],
    },
    {
        "name": "uuid",
        "keywords": ["uuid", "guid", "unique", "identifier"],
        "regex": r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}",
        "explanation": "Matches a UUID/GUID (xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx)",
        "examples": ["550e8400-e29b-41d4-a716-446655440000", "123e4567-e89b-12d3-a456-426614174000"],
    },
    {
        "name": "domain",
        "keywords": ["domain", "hostname", "host", "site", "fqdn", "dns"],
        "regex": r"\b(?:[a-zA-Z0-9](?:[a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}\b",
        "explanation": "Matches a domain name (e.g. example.com, sub.domain.org)",
        "examples": ["example.com", "my-site.co.uk", "sub.domain.org"],
    },
]


def tokenize(text):
    """Lowercase and split text into word tokens, also keeping compound forms."""
    # Get individual words
    words = re.findall(r"[a-z0-9]+", text.lower())
    # Also keep hyphenated/slashed compounds from original text (e.g. "yyyy-mm-dd", "mm/dd")
    compounds = re.findall(r"[a-z0-9]+[-/][a-z0-9]+(?:[-/][a-z0-9]+)*", text.lower())
    return words + compounds


def score_pattern(tokens, pattern):
    """Score a pattern by how many of its keywords appear in the tokens."""
    score = 0
    for kw in pattern["keywords"]:
        kw_lower = kw.lower()
        if kw_lower in tokens:
            # Exact match with a token
            score += 2
            continue
        # Check partial containment
        for t in tokens:
            if t != kw_lower and (t in kw_lower or kw_lower in t):
                score += 0.5
                break

    # Bonus: if pattern name (or name parts) appears directly in tokens
    name_lower = pattern["name"].lower()
    name_parts = name_lower.replace("_", " ").split()
    for np in name_parts:
        if np in tokens:
            score += 2

    return score


def find_best_pattern(description):
    """Find the best matching pattern for a description."""
    tokens = tokenize(description)
    if not tokens:
        return None, []

    scored = []
    for p in PATTERNS:
        s = score_pattern(tokens, p)
        if s > 0:
            scored.append((s, p))

    scored.sort(key=lambda x: x[0], reverse=True)

    if not scored:
        return None, []

    best_score = scored[0][0]
    if best_score < 0.5:
        return None, [sp[1] for sp in scored[:3]]

    best = scored[0][1]
    suggestions = [sp[1] for sp in scored[1:4]]
    return best, suggestions


def format_output_text(pattern, test_string=None):
    """Format pattern output as plain text."""
    lines = []
    lines.append(f"Pattern: {pattern['name']}")
    lines.append(f"Regex:   {pattern['regex']}")
    lines.append(f"Explain: {pattern['explanation']}")
    lines.append("")
    lines.append("Examples:")
    for ex in pattern["examples"]:
        m = re.search(pattern["regex"], ex)
        match_status = "MATCH" if m else "no match"
        lines.append(f"  {ex} -> {match_status}")

    if test_string is not None:
        lines.append("")
        m = re.search(pattern["regex"], test_string)
        if m:
            lines.append(f"Test: \"{test_string}\" -> MATCH (matched: \"{m.group()}\")")
        else:
            lines.append(f"Test: \"{test_string}\" -> NO MATCH")

    return "\n".join(lines)


def format_output_json(pattern, test_string=None):
    """Format pattern output as JSON."""
    result = {
        "name": pattern["name"],
        "regex": pattern["regex"],
        "explanation": pattern["explanation"],
        "examples": pattern["examples"],
    }

    if test_string is not None:
        m = re.search(pattern["regex"], test_string)
        result["test"] = {
            "input": test_string,
            "matched": bool(m),
            "match": m.group() if m else None,
        }

    return json.dumps(result, indent=2)


def list_patterns(fmt="text"):
    """List all available patterns."""
    if fmt == "json":
        items = []
        for p in PATTERNS:
            items.append({
                "name": p["name"],
                "explanation": p["explanation"],
                "regex": p["regex"],
            })
        print(json.dumps(items, indent=2))
    else:
        print("Available patterns:")
        print("")
        for p in PATTERNS:
            print(f"  {p['name']:20s} {p['explanation']}")
    return 0


def main():
    args = sys.argv[1:]

    if not args:
        print("Error: No description provided.", file=sys.stderr)
        print("Usage: regex-helper \"description\" [--test=STRING] [--format=json]", file=sys.stderr)
        print("       regex-helper --list", file=sys.stderr)
        sys.exit(2)

    # Parse flags
    description_parts = []
    test_string = None
    output_format = "text"
    show_list = False

    for arg in args:
        if arg == "--list":
            show_list = True
        elif arg.startswith("--test="):
            test_string = arg[len("--test="):]
        elif arg.startswith("--format="):
            output_format = arg[len("--format="):]
        else:
            description_parts.append(arg)

    if show_list:
        sys.exit(list_patterns(output_format))

    description = " ".join(description_parts).strip()

    if not description:
        print("Error: Empty description.", file=sys.stderr)
        sys.exit(2)

    best, suggestions = find_best_pattern(description)

    if best is None:
        print(f"No matching pattern found for: \"{description}\"", file=sys.stderr)
        if suggestions:
            print("", file=sys.stderr)
            print("Did you mean one of these?", file=sys.stderr)
            for s in suggestions:
                print(f"  - {s['name']}: {s['explanation']}", file=sys.stderr)
        else:
            print("", file=sys.stderr)
            print("Try --list to see all available patterns.", file=sys.stderr)
        sys.exit(1)

    if output_format == "json":
        print(format_output_json(best, test_string))
    else:
        print(format_output_text(best, test_string))

    # If --test was provided, exit 1 if no match
    if test_string is not None:
        m = re.search(best["regex"], test_string)
        if not m:
            sys.exit(1)

    sys.exit(0)


if __name__ == "__main__":
    main()
