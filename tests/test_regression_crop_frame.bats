#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    # Preserve Bats' EXIT trap. The CLI tests exercise terminal cleanup.
    _CLIFX_CURSOR_TRAP_SET=1
    source_lib style terminal ascii
    TERM_COLS=12
    TERM_ROWS=10
    unset CLIFX_MAX_WIDTH CLIFX_MAX_HEIGHT
}

@test "_crop_frame: a narrower viewport bounds padding even when the terminal is wide" {
    TERM_COLS=20
    CLIFX_MAX_WIDTH=4
    assert_equal cdef "$(_crop_frame abcdefgh)"
}

@test "_crop_frame: crop starts at the same column for uneven rows" {
    TERM_COLS=20
    CLIFX_MAX_WIDTH=4
    assert_equal $'cdef\n34' "$(_crop_frame $'abcdefghi\n1234')"
}

@test "_crop_frame: narrow frames keep terminal padding within the viewport" {
    TERM_COLS=12
    assert_equal '     ab' "$(_crop_frame ab)"
    CLIFX_MAX_WIDTH=8
    assert_equal '     ab' "$(_crop_frame ab)"
    CLIFX_MAX_WIDTH=4
    assert_equal '  ab' "$(_crop_frame ab)"
    assert_equal abcd "$(_crop_frame abcd)"
}

@test "_crop_frame: wide colored rows preserve the central cells and their colors" {
    TERM_COLS=20
    CLIFX_MAX_WIDTH=4
    assert_equal $'\033[31mc\033[32mdef\033[0m' \
        "$(_crop_frame $'\033[31mabc\033[32mdefgh\033[0m')"
}
