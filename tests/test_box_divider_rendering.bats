#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    # Preserve Bats' EXIT trap. The CLI tests exercise terminal cleanup.
    _CLIFX_CURSOR_TRAP_SET=1
    source_lib style terminal text box divider
    CONTENT_WIDTH=20
}

assert_row_widths() {
    local expected_width="$1" expected_rows="$2" row rows=0
    while IFS= read -r row; do
        if [ "${#row}" -ne "$expected_width" ]; then
            printf 'expected row width %s, got %s for %q\n' "$expected_width" "${#row}" "$row" >&2
            return 1
        fi
        rows=$((rows + 1))
    done <<< "$3"
    assert_equal "$expected_rows" "$rows"
}

@test "draw_box: all border styles produce rectangles and thick aliases heavy" {
    local style box index=0
    local -a corners=(┌┐└┘ ╔╗╚╝ ╭╮╰╯ ┏┓┗┛)
    for style in single double rounded heavy; do
        box=$(visible_text "$(draw_box 6 3 "$style" "$UI_INFO")")
        [[ "$box" == "${corners[$index]:0:1}"*"${corners[$index]:1:1}"*$'\n'*"${corners[$index]:2:1}"*"${corners[$index]:3:1}" ]]
        assert_row_widths 6 3 "$box"
        index=$((index + 1))
    done
    assert_equal "$(draw_box 6 3 heavy)" "$(draw_box 6 3 thick)"
}

@test "draw_box: supports small outlines with and without an interior row" {
    assert_equal $'┌┐\n└┘' "$(draw_box 2 2 single)"
    assert_equal $'┌┐\n││\n└┘' "$(draw_box 2 3 single)"
}

@test "draw_box_text and draw_panel: colored text and mixed-length rows fit their borders" {
    local box panel
    box=$(visible_text "$(draw_box_text $'\033[32mred\033[0m\nlonger' rounded "$UI_INFO")")
    assert_row_widths 10 6 "$box"
    [[ "$box" == *'red'*'longer'* ]]

    panel=$(visible_text "$(draw_panel double "$UI_INFO" first x third)")
    assert_row_widths 9 7 "$panel"
    [[ "$panel" == *'first'*'x'*'third'* ]]
    assert_equal "$panel" "$(visible_text "$(draw_panel double "$UI_INFO" <<< $'first\nx\nthird')")"
}

@test "draw_header and divider_text: title and rules fill the content width" {
    local header rule
    header=$(visible_text "$(draw_header Config thick "$UI_INFO")")
    rule=$(visible_text "$(divider_text Config thick "$UI_INFO")")
    assert_row_widths 20 1 "$header"
    assert_row_widths 20 1 "$rule"
    [[ "$header" == ━*' Config '*━ ]]
    assert_equal '━━━━━━ Config ━━━━━━' "$rule"
}

@test "divider and blank_lines: render the requested glyphs and number of lines" {
    local index
    local -a styles=(thin thick double dotted dashed wave)
    local -a glyphs=(─ ━ ═ · ╌ '~')
    for ((index=0; index<${#styles[@]}; index++)); do
        assert_equal "${glyphs[$index]}${glyphs[$index]}${glyphs[$index]}" \
            "$(visible_text "$(divider "${styles[$index]}" "$UI_INFO" 3)")"
    done
    assert_equal $'\n\n\nx' "$(blank_lines 3; printf x)"
}
