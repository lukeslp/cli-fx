#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

@test "default theme: includes its black background and honors all README overrides" {
    source_lib style
    export CLIFX_COLOR_FG='\033[38;5;196m'
    export CLIFX_COLOR_GLOW='\033[38;5;197m'
    export CLIFX_COLOR_DIM='\033[38;5;52m'
    export CLIFX_COLOR_ACCENT='\033[38;5;214m'
    source_theme default
    assert_equal "$CLIFX_COLOR_FG" "$THEME_FG"
    assert_equal "$CLIFX_COLOR_GLOW" "$THEME_GLOW"
    assert_equal "$CLIFX_COLOR_DIM" "$THEME_DIM"
    assert_equal "$CLIFX_COLOR_ACCENT" "$THEME_ACCENT"
    [ -n "$THEME_WARN" ]
    assert_equal $'\033[48;5;0m' "$(printf '%b' "$THEME_BG")"
}

@test "source_theme: discovers a theme dropped into the loaded library's theme directory" {
    local fixture="$BATS_TEST_TMPDIR/clifx"
    mkdir -p "$fixture/lib" "$fixture/theme"
    cp "$CLIFX_ROOT/lib/core.sh" "$fixture/lib/"
    cat > "$fixture/theme/test-palette.sh" <<'EOF_THEME'
THEME_FG='\033[38;5;201m'
THEME_BG='\033[48;5;17m'
EOF_THEME

    run bash -c '
        source "$1/lib/core.sh"
        source_theme test-palette || exit
        printf "%b" "$THEME_FG$THEME_BG"
    ' _ "$fixture"
    [ "$status" -eq 0 ]
    assert_equal $'\033[38;5;201m\033[48;5;17m' "$output"
}
