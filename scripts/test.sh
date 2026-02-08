#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PASS=0
FAIL=0

pass() { ((PASS++)); echo "  PASS: $1"; }
fail() { ((FAIL++)); echo "  FAIL: $1 -- $2"; }

check() {
  local desc="$1" expected="$2" actual="$3"
  if [[ "$expected" == "$actual" ]]; then
    pass "$desc"
  else
    fail "$desc" "expected '$expected', got '$actual'"
  fi
}

check_contains() {
  local desc="$1" needle="$2" haystack="$3"
  if echo "$haystack" | grep -qF -- "$needle"; then
    pass "$desc"
  else
    fail "$desc" "output does not contain '$needle'"
  fi
}

echo "Running tests for: regex-helper"
echo "================================"

# Demo runs
echo ""
echo "Demo:"
result=$("$SCRIPT_DIR/run.sh" --demo 2>&1)
check_contains "demo shows email" "email address" "$result"
check_contains "demo shows URL" "URL" "$result"

# Individual patterns
echo ""
echo "Patterns:"

result=$("$SCRIPT_DIR/run.sh" "email address")
echo "test@example.com" | grep -qE "$result" && pass "email regex matches valid email" || fail "email regex" "does not match test@example.com"

result=$("$SCRIPT_DIR/run.sh" "IPv4 address")
echo "192.168.1.1" | grep -qE "$result" && pass "IP regex matches valid IP" || fail "IP regex" "does not match 192.168.1.1"

result=$("$SCRIPT_DIR/run.sh" "hex color code")
echo "#FF5733" | grep -qE "$result" && pass "hex regex matches color" || fail "hex regex" "does not match #FF5733"

result=$("$SCRIPT_DIR/run.sh" "semantic version")
echo "v1.2.3" | grep -qE "$result" && pass "semver regex matches" || fail "semver regex" "does not match v1.2.3"

result=$("$SCRIPT_DIR/run.sh" "UUID")
echo "550e8400-e29b-41d4-a716-446655440000" | grep -qE "$result" && pass "UUID regex matches" || fail "UUID regex" "does not match UUID"

# Test flag
echo ""
echo "Test flag:"
result=$("$SCRIPT_DIR/run.sh" "email address" --test "hello@world.com and bye@test.org")
check_contains "test finds first email" "hello@world.com" "$result"
check_contains "test finds second email" "bye@test.org" "$result"

# Error cases
echo ""
echo "Error cases:"
set +e
"$SCRIPT_DIR/run.sh" 2>/dev/null; rc=$?
set -e
[[ $rc -eq 2 ]] && pass "no args exits 2" || fail "no args" "expected exit 2, got $rc"

set +e
"$SCRIPT_DIR/run.sh" "quantum flux capacitor" 2>/dev/null; rc=$?
set -e
[[ $rc -eq 1 ]] && pass "unknown pattern exits 1" || fail "unknown pattern" "expected exit 1, got $rc"

echo ""
echo "================================"
echo "Results: $PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]] || exit 1
