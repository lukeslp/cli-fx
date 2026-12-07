#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
}

@test "clifx voice: an exported theme glow reaches the renderer" {
    export CLIFX_COLOR_GLOW='\033[38;5;201m'
    run capture_cli "$CLI" voice 'theme check' clear
    assert_cli_ok
    local text
    text=$(cat "$BATS_TEST_TMPDIR/stdout")
    [[ "$text" == *$'\033[38;5;201m'* ]]
}

@test "clifx transition: exported foreground, dim and accent colors reach the renderer" {
    export CLIFX_COLOR_FG='\033[38;5;202m'
    export CLIFX_COLOR_DIM='\033[38;5;203m'
    export CLIFX_COLOR_ACCENT='\033[38;5;204m'
    run capture_cli "$CLI" transition
    assert_cli_ok
    local text
    text=$(cat "$BATS_TEST_TMPDIR/stdout")
    [[ "$text" == *$'\033[38;5;202m'* ]] || return 1
    [[ "$text" == *$'\033[38;5;203m'* ]] || return 1
    [[ "$text" == *$'\033[38;5;204m'* ]]
}
