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
    sleep() { :; }
}

@test "render_art: preserves whitespace and centers colored rows when requested" {
    local art=$'  ab  \n\n cd'
    assert_equal "$art" "$(printf '%s\n' "$art" | render_art)"
    assert_equal $'\033[32m     ab\n    cdef\n\033[0m' \
        "$(render_art $'ab\ncdef' "$UI_SUCCESS" true)"
}

@test "render_art_animated: preserves art and uses the selected delay for each line" {
    sleep() { printf '%s\n' "$1" >> "$BATS_TEST_TMPDIR/delays"; }
    local result
    result=$(render_art_animated $' first\n\nlast ' 50 "$UI_INFO")
    assert_equal $' first\n\nlast ' "$(visible_text "$result")"
    assert_equal $'0.001\n0.001\n0.001' "$(cat "$BATS_TEST_TMPDIR/delays")"
}

@test "assemble_fragments: combines regular files into one colored composition" {
    local fragments="$BATS_TEST_TMPDIR/fragments" result
    mkdir "$fragments" "$fragments/03-directory"
    printf '%s\n' 'first row' > "$fragments/01-top"
    printf '%s\n' 'second row' 'third row' > "$fragments/02-bottom"
    result=$(assemble_fragments "$fragments" "$UI_SUCCESS")
    assert_equal $'\033[32mfirst row\nsecond row\nthird row\n\033[0m' "$result"
}

@test "play_frames: the optional tint wraps the frame in the requested color" {
    local file="$BATS_TEST_TMPDIR/tint.txt" result
    export COLUMNS=8 LINES=4
    printf '%s\n' '--- Frame 1 ---' abcdefgh > "$file"
    result=$(play_frames "$file" 24 1 "$UI_SUCCESS")
    [[ "$result" == *$'\033[32mabcdefgh\033[K\033[0m'* ]]
    assert_terminal_restored "$result"
}

@test "_crop_frame: seeded plain frames fit the viewport and preserve its central cells" {
    local seed=2673 trial width height view_w view_h row top left keep_h frame expected result line
    local alphabet=abcdefghijklmnopqrstuvwxyz
    RANDOM=$seed
    for ((trial=0; trial<250; trial++)); do
        width=$((2 + RANDOM % 24))
        height=$((1 + RANDOM % 12))
        view_w=$((1 + RANDOM % width))
        view_h=$((2 + RANDOM % 11))
        TERM_COLS=$width
        TERM_ROWS=14
        CLIFX_MAX_WIDTH=$view_w
        CLIFX_MAX_HEIGHT=$view_h

        # Horizontal and vertical positions are distinguishable in the input.
        frame=""
        expected=""
        left=$(((width - view_w) / 2))
        keep_h=$height
        if (( keep_h >= view_h )); then keep_h=$((view_h - 1)); fi
        top=$(((height - keep_h) / 2))
        for ((row=0; row<height; row++)); do
            line="${alphabet:row:1}${alphabet:0:$((width - 1))}"
            frame="${frame:+$frame$'\n'}$line"
            if (( row >= top && row < top + keep_h )); then
                expected="${expected:+$expected$'\n'}${line:left:view_w}"
            fi
        done

        result=$(_crop_frame "$frame") || return 1
        if [ "$result" != "$expected" ]; then
            printf 'seed=%s case=%s viewport=%sx%s input=%q expected=%q actual=%q\n' \
                "$seed" "$trial" "$view_w" "$view_h" "$frame" "$expected" "$result" >&2
            return 1
        fi
    done
}
