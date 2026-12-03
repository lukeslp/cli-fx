#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

read_background() (
    source_theme default
    printf '%s\n' "$THEME_BG"
)

@test "default theme honors an exported background override and keeps its fallback" {
    export CLIFX_COLOR_BG='\033[48;5;196m'
    assert_equal "$CLIFX_COLOR_BG" "$(read_background)"

    export CLIFX_COLOR_BG='\033[48;2;1;2;3m'
    assert_equal "$CLIFX_COLOR_BG" "$(read_background)"

    export CLIFX_COLOR_BG=''
    assert_equal '\033[48;5;0m' "$(read_background)"
    unset CLIFX_COLOR_BG
    assert_equal '\033[48;5;0m' "$(read_background)"
}
