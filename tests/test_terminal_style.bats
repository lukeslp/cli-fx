#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    # Preserve Bats' EXIT trap. The CLI tests exercise terminal cleanup.
    _CLIFX_CURSOR_TRAP_SET=1
    source_lib style terminal
    TERM_COLS=40
}

@test "terminal: cursor and screen primitives emit exact ANSI sequences" {
    assert_equal $'\033[?25l' "$(hide_cursor)"
    assert_equal $'\033[?25h' "$(show_cursor)"
    assert_equal $'\033[4;19H' "$(move_cursor 4 19)"
    assert_equal $'\033[s' "$(save_cursor)"
    assert_equal $'\033[u' "$(restore_cursor)"
    assert_equal $'\033[2J\033[H' "$(clear_screen)"
    assert_equal $'\033[2K' "$(clear_line)"
}

@test "center_col: uses the terminal width and clamps overwide text to column one" {
    assert_equal 18 "$(center_col abcd)"
    assert_equal 1 "$(center_col 'This sentence is longer than forty columns.')"
}

@test "style: SGR constructors and RGB conversion select the requested palette colors" {
    assert_equal $'\033[38;5;196m' "$(fg 196)"
    assert_equal $'\033[48;5;21m' "$(bg 21)"
    # Nearest xterm entry to (255, 128, 0) is 208, (255, 135, 0); 214 is (255, 175, 0).
    assert_equal $'\033[38;5;208m' "$(fg_rgb 255 128 0)"
    assert_equal $'\033[48;5;21m' "$(bg_rgb 0 0 255)"
    assert_equal $'\033[0m' "$(style_reset)"
    assert_equal 16 "$(color_256 0 0 0)"
    assert_equal 231 "$(color_256 255 255 255)"
}

@test "supports_256_color: uses the terminal's reported color count" {
    tput() {
        [ "$1" = colors ] || return 2
        case "$TERM" in
            xterm-256color) echo 256 ;;
            xterm-direct) echo 16777216 ;;
            xterm) echo 8 ;;
            dumb) return 1 ;;
        esac
    }

    TERM=xterm-256color supports_256_color
    TERM=xterm-direct supports_256_color
    TERM=xterm run supports_256_color
    [ "$status" -eq 1 ]
    TERM=dumb run supports_256_color
    [ "$status" -eq 1 ]
}

@test "supports_truecolor: recognizes truecolor and 24bit COLORTERM values" {
    TERM=xterm-256color COLORTERM=truecolor supports_truecolor
    TERM=xterm-256color COLORTERM=24bit supports_truecolor
    TERM=xterm-256color COLORTERM=256color run supports_truecolor
    [ "$status" -eq 1 ]
    unset COLORTERM
    TERM=xterm run supports_truecolor
    [ "$status" -eq 1 ]
}
