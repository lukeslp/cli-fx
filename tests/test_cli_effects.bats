#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
}

check_effects() {
    local effect failed=0
    local -a args
    while IFS='|' read -r -a args; do
        effect=${args[0]}
        run capture_cli "$CLI" "${args[@]}"
        if ! assert_cli_ok || ! assert_terminal_restored "$(cat "$BATS_TEST_TMPDIR/stdout")"; then
            printf 'effect %s, invocation:' "$effect" >&2
            printf ' %q' "${args[@]}" >&2
            printf '\n' >&2
            failed=1
        elif ! [ -s "$BATS_TEST_TMPDIR/stdout" ]; then
            printf 'effect %s produced no output\n' "$effect" >&2
            failed=1
        fi
    done
    return "$failed"
}

@test "clifx: core effects run headlessly and restore the terminal" {
    check_effects <<'EOF_EFFECTS'
glitch|4|3
static|2
flicker|5
styled_frame|SYSTEM ONLINE
build_text|Loading...|25
corruption|printf "test output"
heartbeat|5|◈
transition
color_wave|3|down
fake_install
credits
EOF_EFFECTS
}

@test "clifx: screen corruption effects run headlessly and restore the terminal" {
    check_effects <<'EOF_EFFECTS'
screen_tear|3|2
scanlines|3|20
chromatic_aberration|SIGNAL LOST|3
signal_noise|3|3|30
datamosh|3|3
EOF_EFFECTS
}

@test "clifx: spatial effects run headlessly and restore the terminal" {
    check_effects <<'EOF_EFFECTS'
rain|5|15
spiral|10|out
ripple|3|40
orbit|8|5|@
EOF_EFFECTS
}

@test "clifx: theater effects run headlessly and restore the terminal" {
    check_effects <<'EOF_EFFECTS'
hex_dump|30|60
waveform|5|30
process_tree|100
EOF_EFFECTS
}

@test "clifx: atmosphere effects run headlessly and restore the terminal" {
    check_effects <<'EOF_EFFECTS'
vignette|4|3
plasma|4|30
breathe|4|░
afterimage|hello world
typewriter_rewind|i was going to say something|never mind|35
EOF_EFFECTS
}

@test "clifx: an unknown effect exits nonzero and points to usage" {
    run capture_cli "$CLI" no-such-effect
    [ "$status" -ne 0 ]
    local diagnostic
    diagnostic=$(cat "$BATS_TEST_TMPDIR/stderr")
    [[ "$diagnostic" == *no-such-effect* && "$diagnostic" == *usage* ]]
}

@test "clifx: help and list aliases dispatch to their documented commands" {
    local option expected
    for option in -h --help help -l --list list; do
        case "$option" in
            -h|--help|help) expected='Usage:' ;;
            *) expected='Effects' ;;
        esac
        run capture_cli "$CLI" "$option"
        assert_cli_ok
        [[ "$(visible_text "$(cat "$BATS_TEST_TMPDIR/stdout")")" == *"$expected"* ]]
    done
}

@test "clifx flicker: uses the default count and ignores trailing operands" {
    # The dispatcher documents one optional operand. Trailing operands
    # being ignored is current behavior and is not specified in the README.
    local text default_count extra_count
    run capture_cli "$CLI" flicker
    assert_cli_ok
    text=$(cat "$BATS_TEST_TMPDIR/stdout")
    default_count=$(printf '%s' "$text" | awk '{ n += gsub(/\033\[\?5h/, "") } END { print n }')
    [ "$default_count" -eq 5 ]

    run capture_cli "$CLI" flicker 2 unused
    assert_cli_ok
    text=$(cat "$BATS_TEST_TMPDIR/stdout")
    extra_count=$(printf '%s' "$text" | awk '{ n += gsub(/\033\[\?5h/, "") } END { print n }')
    [ "$extra_count" -eq 2 ]
}
