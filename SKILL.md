---
name: regex-helper
description: Converts plain English descriptions into regex patterns using a built-in pattern library with fuzzy keyword matching
version: 0.1.0
license: Apache-2.0
tags:
  - regex
  - utility
  - text-processing
  - pattern-matching
---

# regex-helper

A tool that translates plain English descriptions into working regex patterns.

## Usage

```bash
# Get a regex from a description
./run.sh "match an email address"

# Test a regex against a string
./run.sh "email" --test="user@example.com"

# List all available patterns
./run.sh --list

# Get JSON output
./run.sh "URL" --format=json
```

## How It Works

The tool maintains a library of ~20 common regex patterns. When you provide a
description, it tokenizes your input into keywords and scores each pattern in the
library by how many of its keywords appear in your description. The highest-scoring
pattern is returned along with an explanation and example matches.

## Exit Codes

- `0` - Pattern found (and test passed, if --test was used)
- `1` - No matching pattern found, or --test string did not match
- `2` - Error (invalid arguments, empty input, etc.)
