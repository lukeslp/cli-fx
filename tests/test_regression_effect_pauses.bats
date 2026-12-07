#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
    export CLIFX_TEST_SLEEP_LOG="$BATS_TEST_TMPDIR/delays"
}

check_pauses() {
    local speed="$1" expected="$2"
    shift 2
    local count
    count=$(printf '%s\n' "$expected" | wc -l)
    : > "$CLIFX_TEST_SLEEP_LOG"
    export CLIFX_SPEED_MULT="$speed"
    run capture_cli "$CLI" "$@"
    assert_cli_ok
    assert_equal "$expected" "$(tail -n "$((count))" "$CLIFX_TEST_SLEEP_LOG")"
}

@test "fake_install scales both final pauses with the speed multiplier" {
    check_pauses 50 $'1.000\n0.500' fake_install
    check_pauses 200 $'4.000\n2.000' fake_install
    check_pauses 100 $'2.000\n1.000' fake_install
}

@test "afterimage scales the bright flash pause with the speed multiplier" {
    check_pauses 50 $'0.500\n0.050\n0.300\n0.250\n0.200\n0.200\n0.150' afterimage X
    check_pauses 100 $'1.000\n0.100\n0.600\n0.500\n0.400\n0.400\n0.300' afterimage X
}

@test "typewriter_rewind scales the pause after replacement text" {
    check_pauses 50 $'0.025\n0.500' typewriter_rewind X Y 100
    check_pauses 200 $'0.100\n2.000' typewriter_rewind X Y 100
    check_pauses 100 $'0.050\n1.000' typewriter_rewind X Y 100
}
