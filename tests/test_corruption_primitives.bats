#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    # Preserve Bats' EXIT trap. The CLI tests exercise terminal cleanup.
    _CLIFX_CURSOR_TRAP_SET=1
    source_lib style terminal text animation progress corruption
    source_theme default
    TERM_ROWS=3
    TERM_COLS=20
    sleep() { :; }
}

@test "corrupted_install_sequence: progression, resolving and completion use their documented levels" {
    local result
    result=$(visible_text "$(corrupted_install_sequence 1)")
    [[ "$result" == *verified*installed*failed*'???'* ]]
    result=$(visible_text "$(corrupted_install_sequence 2)")
    [[ "$result" == *resolving*resolved* ]]
    result=$(visible_text "$(corrupted_install_sequence 3)")
    [[ "$result" == *assembling*built* ]]
}

@test "glitch_wash: draws each screen row then restores the cursor" {
    local result
    RANDOM=1281
    result=$(glitch_wash 50 10 SIGNAL)
    [[ "$result" == *$'\033[1;1H'*$'\033[2;1H'*$'\033[3;1H'* ]]
    [[ "$result" == *$'\033[1;1H\033[2K\033[2;1H\033[2K\033[3;1H\033[2K'* ]]
    assert_terminal_restored "$result"
}

@test "script_freeze: repeats the message while progress remains stuck" {
    local result
    result=$(script_freeze 'Waiting for signal' 1000 42)
    [[ "$result" == *'Waiting for signal [42%]'*'Waiting for signal [42%]'* ]]
}
