#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
    styles=(whisper speak shout corrupt fragment clear)
}

# Reconstruct text after the effect overwrites an occasional glitch glyph.
voice_text() {
    visible_text "$1" | sed -E $':again\ns/[^\x08]\x08//g\nt again'
}

check_voice_text() {
    local style="$1" message="$2" expected="$3" rendered raw
    run capture_cli "$CLI" voice "$message" "$style"
    assert_cli_ok || return 1
    raw=$(cat "$BATS_TEST_TMPDIR/stdout")
    assert_terminal_restored "$raw" || return 1
    rendered=$(voice_text "$raw")
    if [[ "$rendered" != *"$expected"* ]]; then
        printf 'voice %s did not render %q\n' "$style" "$expected" >&2
        return 1
    fi
}

@test "clifx voice: all six styles render quoted text and Unicode" {
    local style failed=0
    for style in "${styles[@]}"; do
        if [[ "$style" == shout ]]; then
            check_voice_text "$style" '"spark◈"' '"SPARK◈"' || failed=1
        else
            check_voice_text "$style" '"spark◈"' '"spark◈"' || failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}

@test "clifx voice: all six styles render a long message through its last character" {
    local style message expected failed=0
    printf -v message 'start%01024dend' 0
    for style in "${styles[@]}"; do
        expected=$message
        if [[ "$style" == shout ]]; then
            printf -v expected 'START%01024dEND' 0
        fi
        check_voice_text "$style" "$message" "$expected" || failed=1
    done
    [ "$failed" -eq 0 ]
}

@test "clifx voice: fragment scatters text across rows while preserving word order" {
    local message='abcdefghijklmnopqrstuvwxyz abcdefghijklmnopqrstuv wxyz' rendered
    run capture_cli "$CLI" voice "$message" fragment
    assert_cli_ok
    rendered=$(visible_text "$(cat "$BATS_TEST_TMPDIR/stdout")")
    [[ "$rendered" == *abcdefghijklmnopqrstuvwxyz*$'\n'*abcdefghijklmnopqrstuv* ]]
    assert_equal "$message" "$(printf '%s\n' "$rendered" | awk 'NF {$1=$1; print}' | paste -sd ' ' -)"
}

@test "clifx voice: unknown styles give a clear diagnostic" {
    run capture_cli "$CLI" voice hello no-such-style
    [ "$status" -ne 0 ]
    [[ "$(cat "$BATS_TEST_TMPDIR/stderr")" == *"Unknown voice style: no-such-style"* ]]
}

@test "clifx voice: speak frames text by default, shout is inverted and bold, and clear centers it" {
    local out
    run capture_cli "$CLI" voice hello
    assert_cli_ok
    out=$(cat "$BATS_TEST_TMPDIR/stdout")
    [[ "$out" == *'▐'*'▌'* ]]

    run capture_cli "$CLI" voice hello shout
    assert_cli_ok
    out=$(cat "$BATS_TEST_TMPDIR/stdout")
    [[ "$out" == *$'\033[7m'*$'\033[1m'*HELLO* ]]

    run capture_cli "$CLI" voice hello clear
    assert_cli_ok
    out=$(visible_text "$(cat "$BATS_TEST_TMPDIR/stdout")")
    [[ "${out#$'\n'}" == "$(printf '%17shello' '')" ]]
}
