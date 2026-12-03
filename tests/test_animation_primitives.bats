#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    # Preserve Bats' EXIT trap. The CLI tests exercise terminal cleanup.
    _CLIFX_CURSOR_TRAP_SET=1
    source_lib style terminal animation
    TERM_ROWS=3
    TERM_COLS=4
    sleep() { :; }
}

@test "sweep_down and sweep_up fill each row in opposite orders" {
    local down up
    down=$(sweep_down x "$UI_INFO" 10)
    up=$(sweep_up x "$UI_INFO" 10)
    assert_terminal_restored "$down"
    assert_terminal_restored "$up"
    [[ "$down" == *$'\033[1;1H'*xxxx*$'\033[2;1H'*xxxx*$'\033[3;1H'*xxxx* ]]
    [[ "$up" == *$'\033[3;1H'*xxxx*$'\033[2;1H'*xxxx*$'\033[1;1H'*xxxx* ]]
}

@test "pulse: repeats the text at the selected position in both colors" {
    local result matches
    result=$(pulse ALERT 2 3 2 "$UI_WARN" "$DIM")
    assert_terminal_restored "$result"
    local bright=$'\033[2;3H\033[33mALERT\033[0m'
    local dim=$'\033[2;3H\033[2mALERT\033[0m'
    matches="${result#*$'\033[?25l'}"
    assert_equal "$bright$dim$bright$dim"$'\033[?25h' "$matches"
}

@test "flash_screen: toggles reverse video once per requested flash" {
    local result
    result=$(flash_screen 2)
    assert_equal $'\033[?25l\033[?5h\033[?5l\033[?5h\033[?5l\033[?25h' "$result"
}

@test "fill_random: draws the requested density using the supplied characters inside the terminal" {
    local result rest token draws=0
    local position='^([1-3]);([1-4])H[xy]'
    RANDOM=1927
    result=$(fill_random xy "" 50)
    assert_terminal_restored "$result"
    rest=${result#$'\033[?25l'}
    rest=${rest%$'\033[?25h'}
    while [ -n "$rest" ]; do
        [[ "$rest" == $'\033['* ]]
        rest=${rest#$'\033['}
        if ! [[ "$rest" =~ $position ]]; then
            printf 'seed=1927 fill_random xy 50: invalid cell in %q\n' "$rest" >&2
            return 1
        fi
        token=${BASH_REMATCH[0]}
        rest=${rest#"$token"}
        draws=$((draws + 1))
    done
    [ "$draws" -eq 6 ]
}

@test "clear_sweep: clears each row in the selected direction" {
    assert_equal $'\033[?25l\033[1;1H\033[2K\033[2;1H\033[2K\033[3;1H\033[2K\033[?25h' \
        "$(clear_sweep down 10)"
    assert_equal $'\033[?25l\033[3;1H\033[2K\033[2;1H\033[2K\033[1;1H\033[2K\033[?25h' \
        "$(clear_sweep up 10)"
}
