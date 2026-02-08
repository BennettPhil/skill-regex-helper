#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUN="$SCRIPT_DIR/run.sh"

PASSED=0
FAILED=0
TOTAL=0

pass() {
    PASSED=$((PASSED + 1))
    TOTAL=$((TOTAL + 1))
    echo "  PASS: $1"
}

fail() {
    FAILED=$((FAILED + 1))
    TOTAL=$((TOTAL + 1))
    echo "  FAIL: $1"
    if [ -n "${2:-}" ]; then
        echo "        $2"
    fi
}

# Helper: run a command, capture output and exit code without letting set -e kill us
run_capture() {
    local rc=0
    OUTPUT=$("$@" 2>&1) || rc=$?
    CAPTURED_RC=$rc
}

echo "=== regex-helper test suite ==="
echo ""

# ---------------------------------------------------------------
# Test 1: "email" returns email regex
# ---------------------------------------------------------------
echo "Test 1: 'email' -> email regex"
run_capture "$RUN" "email"
if echo "$OUTPUT" | grep -qF -- "email"; then
    if echo "$OUTPUT" | grep -qF -- "@"; then
        pass "'email' found email pattern with @ in regex"
    else
        fail "'email' found pattern but no @ in regex" "$OUTPUT"
    fi
else
    fail "'email' did not find email pattern" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 2: "match a URL" returns URL regex
# ---------------------------------------------------------------
echo "Test 2: 'match a URL' -> URL regex"
run_capture "$RUN" "match a URL"
if echo "$OUTPUT" | grep -qF -- "url"; then
    if echo "$OUTPUT" | grep -qF -- "http"; then
        pass "'match a URL' found URL pattern"
    else
        fail "'match a URL' found pattern but missing http" "$OUTPUT"
    fi
else
    fail "'match a URL' did not find URL pattern" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 3: "IP address" returns IPv4 regex
# ---------------------------------------------------------------
echo "Test 3: 'IP address' -> IPv4 regex"
run_capture "$RUN" "IP address"
if echo "$OUTPUT" | grep -qF -- "ipv4"; then
    pass "'IP address' found IPv4 pattern"
elif echo "$OUTPUT" | grep -qF -- "IPv4"; then
    pass "'IP address' found IPv4 pattern"
else
    fail "'IP address' did not find IPv4 pattern" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 4: "date in YYYY-MM-DD format" returns ISO date regex
# ---------------------------------------------------------------
echo "Test 4: 'date in YYYY-MM-DD format' -> ISO date regex"
run_capture "$RUN" "date in YYYY-MM-DD format"
if echo "$OUTPUT" | grep -qF -- "date_iso"; then
    pass "'date in YYYY-MM-DD format' found ISO date pattern"
elif echo "$OUTPUT" | grep -qF -- "ISO"; then
    pass "'date in YYYY-MM-DD format' found ISO date pattern"
else
    fail "'date in YYYY-MM-DD format' did not find ISO date pattern" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 5: --test flag with matching string (email)
# ---------------------------------------------------------------
echo "Test 5: --test with matching string"
run_capture "$RUN" "email" "--test=user@example.com"
if [ "$CAPTURED_RC" -eq 0 ]; then
    if echo "$OUTPUT" | grep -qF -- "MATCH"; then
        pass "--test with matching email returned MATCH and exit 0"
    else
        fail "--test with matching email exited 0 but no MATCH in output" "$OUTPUT"
    fi
else
    fail "--test with matching email exited with $CAPTURED_RC (expected 0)" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 6: --test flag with non-matching string
# ---------------------------------------------------------------
echo "Test 6: --test with non-matching string"
run_capture "$RUN" "email" "--test=not-an-email"
if [ "$CAPTURED_RC" -eq 1 ]; then
    if echo "$OUTPUT" | grep -qF -- "NO MATCH"; then
        pass "--test with non-matching string returned NO MATCH and exit 1"
    else
        fail "--test with non-matching string exited 1 but no NO MATCH in output" "$OUTPUT"
    fi
else
    fail "--test with non-matching string: expected exit 1 got $CAPTURED_RC" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 7: --list shows all patterns
# ---------------------------------------------------------------
echo "Test 7: --list shows all patterns"
run_capture "$RUN" --list
if [ "$CAPTURED_RC" -eq 0 ]; then
    FOUND_ALL=true
    for NAME in email url ipv4 uuid domain hex_color; do
        if ! echo "$OUTPUT" | grep -qF -- "$NAME"; then
            FOUND_ALL=false
            fail "--list missing pattern: $NAME"
        fi
    done
    if [ "$FOUND_ALL" = true ]; then
        pass "--list shows all expected patterns"
    fi
else
    fail "--list exited with $CAPTURED_RC (expected 0)" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 8: --format=json produces valid JSON
# ---------------------------------------------------------------
echo "Test 8: --format=json produces valid JSON"
run_capture "$RUN" "email" --format=json
if [ "$CAPTURED_RC" -eq 0 ]; then
    if echo "$OUTPUT" | python3 -c "import sys, json; json.load(sys.stdin)" 2>/dev/null; then
        if echo "$OUTPUT" | grep -qF -- '"regex"'; then
            pass "--format=json produces valid JSON with regex field"
        else
            fail "--format=json valid JSON but missing regex field" "$OUTPUT"
        fi
    else
        fail "--format=json output is not valid JSON" "$OUTPUT"
    fi
else
    fail "--format=json exited with $CAPTURED_RC (expected 0)" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 9: Unknown description shows suggestions
# ---------------------------------------------------------------
echo "Test 9: Unknown description shows suggestions or error"
run_capture "$RUN" "quantum flux capacitor"
if [ "$CAPTURED_RC" -eq 1 ]; then
    if echo "$OUTPUT" | grep -qF -- "No matching pattern"; then
        pass "Unknown description returns exit 1 with 'No matching pattern'"
    else
        fail "Unknown description returned exit 1 but missing expected message" "$OUTPUT"
    fi
else
    fail "Unknown description returned exit $CAPTURED_RC (expected 1)" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 10: Empty input fails with exit 2
# ---------------------------------------------------------------
echo "Test 10: Empty input fails with exit 2"
run_capture "$RUN" ""
if [ "$CAPTURED_RC" -eq 2 ]; then
    pass "Empty input returns exit 2"
else
    fail "Empty input returned exit $CAPTURED_RC (expected 2)" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 11: No arguments fails with exit 2
# ---------------------------------------------------------------
echo "Test 11: No arguments fails with exit 2"
run_capture "$RUN"
if [ "$CAPTURED_RC" -eq 2 ]; then
    pass "No arguments returns exit 2"
else
    fail "No arguments returned exit $CAPTURED_RC (expected 2)" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 12: --list --format=json produces valid JSON array
# ---------------------------------------------------------------
echo "Test 12: --list --format=json produces valid JSON array"
run_capture "$RUN" --list --format=json
if [ "$CAPTURED_RC" -eq 0 ]; then
    COUNT=$(echo "$OUTPUT" | python3 -c "import sys, json; d=json.load(sys.stdin); print(len(d))" 2>/dev/null)
    if [ -n "$COUNT" ] && [ "$COUNT" -ge 20 ]; then
        pass "--list --format=json returns JSON array with $COUNT patterns (>= 20)"
    elif [ -n "$COUNT" ]; then
        fail "--list --format=json returns only $COUNT patterns (expected >= 20)"
    else
        fail "--list --format=json output is not valid JSON array" "$OUTPUT"
    fi
else
    fail "--list --format=json exited with $CAPTURED_RC (expected 0)" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 13: --test with --format=json
# ---------------------------------------------------------------
echo "Test 13: --test with --format=json includes test result"
run_capture "$RUN" "email" "--test=hello@world.com" --format=json
if [ "$CAPTURED_RC" -eq 0 ]; then
    HAS_TEST=$(echo "$OUTPUT" | python3 -c "import sys, json; d=json.load(sys.stdin); print('yes' if 'test' in d and d['test']['matched'] else 'no')" 2>/dev/null)
    if [ "$HAS_TEST" = "yes" ]; then
        pass "--test with --format=json includes test result with matched=true"
    else
        fail "--test with --format=json missing or incorrect test field" "$OUTPUT"
    fi
else
    fail "--test with --format=json exited with $CAPTURED_RC" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 14: phone number lookup
# ---------------------------------------------------------------
echo "Test 14: 'phone number' -> phone regex"
run_capture "$RUN" "phone number"
if echo "$OUTPUT" | grep -qF -- "phone"; then
    pass "'phone number' found phone pattern"
else
    fail "'phone number' did not find phone pattern" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Test 15: UUID lookup
# ---------------------------------------------------------------
echo "Test 15: 'UUID' -> UUID regex"
run_capture "$RUN" "UUID"
if echo "$OUTPUT" | grep -qF -- "uuid"; then
    pass "'UUID' found UUID pattern"
elif echo "$OUTPUT" | grep -qF -- "UUID"; then
    pass "'UUID' found UUID pattern"
else
    fail "'UUID' did not find UUID pattern" "$OUTPUT"
fi

# ---------------------------------------------------------------
# Summary
# ---------------------------------------------------------------
echo ""
echo "=== Results: $PASSED/$TOTAL passed, $FAILED failed ==="

if [ "$FAILED" -gt 0 ]; then
    exit 1
fi

echo "All tests passed!"
exit 0
