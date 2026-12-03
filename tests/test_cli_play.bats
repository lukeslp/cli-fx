#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
    cat > "$FIXTURE/ascii-animations/mini-test.txt" <<'EOF_FRAMES'
--- Frame 1 ---
a0xABy0b
a1xCDy1b
a2xEFy2b
a3xGHy3b
a4xIJy4b
--- Frame 2 ---
b0xKLz0a
b1xMNz1a
b2xOPz2a
b3xQRz3a
b4xSTz4a
EOF_FRAMES
}

@test "clifx play: FPS changes frame pacing and finite loops replay both frames in order" {
    export COLUMNS=8 LINES=8 CLIFX_TEST_SLEEP_LOG="$BATS_TEST_TMPDIR/delays"
    local frames fast_delay slow_delay
    run capture_cli timeout 3 "$CLI" play mini-test 10 2
    assert_cli_ok
    assert_terminal_restored "$(cat "$BATS_TEST_TMPDIR/stdout")"
    frames=$(visible_text "$(cat "$BATS_TEST_TMPDIR/stdout")" |
        grep -E '[ab]0x' | sed -E 's/.*([ab]0x[A-Z]{2}[yz]0[ab]).*/\1/')
    assert_equal $'a0xABy0b\nb0xKLz0a\na0xABy0b\nb0xKLz0a' "$frames"
    [ "$(wc -l < "$CLIFX_TEST_SLEEP_LOG")" -eq 4 ]
    fast_delay=$(head -n 1 "$CLIFX_TEST_SLEEP_LOG")

    : > "$CLIFX_TEST_SLEEP_LOG"
    run capture_cli timeout 3 "$CLI" play mini-test 5 1
    assert_cli_ok
    [ "$(wc -l < "$CLIFX_TEST_SLEEP_LOG")" -eq 2 ]
    slow_delay=$(head -n 1 "$CLIFX_TEST_SLEEP_LOG")
    awk -v a="$fast_delay" -v b="$slow_delay" 'BEGIN { exit !(a > 0 && b == 2*a) }'
}

@test "clifx play: width and height overrides retain the center of each frame" {
    export COLUMNS=8 LINES=8 CLIFX_MAX_WIDTH=4 CLIFX_MAX_HEIGHT=4
    run capture_cli timeout 3 "$CLI" play mini-test 24 1
    assert_cli_ok
    # Insert a separator at end-of-frame before stripping ANSI sequences.
    local frames
    frames=$(sed $'s/\033\\[J/|/g' "$BATS_TEST_TMPDIR/stdout" |
        tr '|' '\n')
    frames=$(visible_text "$frames")
    # The frame crop docstring reserves one viewport row for terminal safety.
    assert_equal $'xCDy\nxEFy\nxGHy\nxMNz\nxOPz\nxQRz' "$frames"
}

@test "clifx play: omitted FPS and loop count play one loop at 12 FPS" {
    export CLIFX_TEST_SLEEP_LOG="$BATS_TEST_TMPDIR/delays"
    run capture_cli timeout 3 "$CLI" play mini-test
    assert_cli_ok
    local defaults
    defaults=$(cat "$CLIFX_TEST_SLEEP_LOG")
    [ "$(wc -l < "$CLIFX_TEST_SLEEP_LOG")" -eq 2 ]

    : > "$CLIFX_TEST_SLEEP_LOG"
    run capture_cli timeout 3 "$CLI" play mini-test 12 1
    assert_cli_ok
    assert_equal "$defaults" "$(cat "$CLIFX_TEST_SLEEP_LOG")"
}

@test "clifx play: zero loops keeps replaying until the timeout stops it" {
    export CLIFX_TEST_SLEEP_LOG="$BATS_TEST_TMPDIR/delays"
    run capture_cli timeout 1 "$CLI" play mini-test 24 0
    [ "$status" -eq 124 ]
    [ ! -s "$BATS_TEST_TMPDIR/stderr" ]
    [ "$(wc -l < "$CLIFX_TEST_SLEEP_LOG")" -gt 2 ]
}
