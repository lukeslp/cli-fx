#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
}

@test "clifx effects honor the exported speed multiplier" {
    export CLIFX_SPEED_MULT=50 CLIFX_TEST_SLEEP_LOG="$BATS_TEST_TMPDIR/delays"
    run capture_cli "$CLI" heartbeat 1 X
    assert_cli_ok
    assert_equal $'0.100\n0.300' "$(cat "$CLIFX_TEST_SLEEP_LOG")"
}

@test "clifx heartbeat: omitted speed uses normal pacing and 200 percent doubles it" {
    export CLIFX_TEST_SLEEP_LOG="$BATS_TEST_TMPDIR/delays"
    unset CLIFX_SPEED_MULT
    run capture_cli "$CLI" heartbeat 1 X
    assert_cli_ok
    assert_equal $'0.200\n0.600' "$(cat "$CLIFX_TEST_SLEEP_LOG")"

    : > "$CLIFX_TEST_SLEEP_LOG"
    export CLIFX_SPEED_MULT=200
    run capture_cli "$CLI" heartbeat 1 X
    assert_cli_ok
    assert_equal $'0.400\n1.200' "$(cat "$CLIFX_TEST_SLEEP_LOG")"
}
