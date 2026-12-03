#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    # Preserve Bats' EXIT trap. The CLI tests exercise terminal cleanup.
    _CLIFX_CURSOR_TRAP_SET=1
    source_lib style terminal text
    TERM_COLS=40
    sleep() { :; }
}

property_failure() {
    printf 'seed=%s case=%s width=%s input=%q output=%q (%s)\n' \
        "$seed" "$trial" "$width" "$input" "$result" "$1" >&2
    return 1
}

@test "type_text: preserves punctuation and line breaks within the selected color" {
    local text=$'Hi, friend!\n"Ready?"'
    assert_equal "$(printf '%b%s%b' "$UI_SUCCESS" "$text" "$RESET")" \
        "$(type_text "$text" 30 "$UI_SUCCESS")"
}

@test "indent: handles stdin and explicit text without losing blank lines or backslashes" {
    local text=$'one\n\n  two\\three'
    local expected=$'   one\n   \n     two\\three'
    assert_equal "$expected" "$(printf '%s\n' "$text" | indent 3)"
    assert_equal "$expected" "$(indent "$text" 3)"
}

@test "wrap_text: seeded widths break at word boundaries and preserve word order" {
    local seed=4769 trial width input result
    local count word expected line words word_len
    local alphabet=abcdefghijklmnopqrstuvwxyz
    RANDOM=$seed
    for ((trial=0; trial<250; trial++)); do
        width=$((1 + RANDOM % 32))
        count=$((1 + RANDOM % 10))
        expected=""
        input=""
        while (( count > 0 )); do
            word_len=$((1 + RANDOM % 26))
            word=${alphabet:0:word_len}
            expected="${expected:+$expected }$word"
            input="${input:+$input}"$' \t\n'"$word"
            count=$((count - 1))
        done

        result=$(wrap_text "$input" "$width") || return 1
        words=""
        while IFS= read -r line; do
            if (( ${#line} > width )) && [[ "$line" == *' '* ]]; then
                property_failure 'overlong line contains more than one word'
                return 1
            fi
            words="${words:+$words }$line"
        done <<< "$result"
        if [ "$words" != "$expected" ]; then
            property_failure 'joining wrapped lines changed the words'
            return 1
        fi
    done
}

@test "truncate_text: seeded lengths preserve short input and include the suffix when truncated" {
    local seed=8719 trial width input result length suffix='[cut]'
    local alphabet=abcdefghijklmnopqrstuvwxyz
    RANDOM=$seed
    for ((trial=0; trial<250; trial++)); do
        width=$((5 + RANDOM % 25))
        length=$((RANDOM % 27))
        input=${alphabet:0:length}
        result=$(truncate_text "$input" "$width" "$suffix") || return 1
        if (( length <= width )); then
            if [ "$result" != "$input" ]; then
                property_failure 'text at or below the limit changed'
                return 1
            fi
        elif [[ ${#result} -ne "$width" || "$result" != "${input:0:$((width - ${#suffix}))}$suffix" ]]; then
            property_failure 'truncation must fit the width and end with the suffix'
            return 1
        fi
    done
}

@test "pad_text: seeded widths and alignments produce the requested visible width" {
    local seed=7213 trial width input result length align visible left_padding expected
    local alphabet=abcdefghijklmnopqrstuvwxyz
    RANDOM=$seed
    for ((trial=0; trial<250; trial++)); do
        width=$((1 + RANDOM % 32))
        length=$((RANDOM % (width + 1)))
        input=${alphabet:0:length}
        for align in left right center; do
            result=$(pad_text "$input" "$width" "$align") || return 1
            visible=$(visible_text "$result")
            if [[ ${#visible} -ne "$width" || "$visible" != *"$input"* ]]; then
                property_failure "padding lost or changed text ($align alignment)"
                return 1
            fi
            case "$align" in
                left) [[ "$visible" == "$input"* ]] || property_failure 'text did not start at the left edge' || return 1 ;;
                right) [[ "$visible" == *"$input" ]] || property_failure 'text did not end at the right edge' || return 1 ;;
                center)
                    left_padding=$(((width - ${#input}) / 2))
                    printf -v expected '%*s%s' "$left_padding" '' "$input"
                    [[ "$visible" == "$expected"* ]] ||
                        property_failure 'incorrect center padding' || return 1
                    ;;
            esac
        done
    done
}

@test "center_text: seeded terminal widths center colored text to within one column" {
    local seed=1392 trial width input result visible length left right
    local alphabet=abcdefghijklmnopqrstuvwxyz
    RANDOM=$seed
    for ((trial=0; trial<250; trial++)); do
        width=$((8 + RANDOM % 72))
        length=$((1 + RANDOM % 7))
        input=${alphabet:0:length}
        TERM_COLS=$width
        result=$(center_text "$input" "$UI_SUCCESS") || return 1
        visible=$(visible_text "$result")
        left=${visible%%"$input"*}
        right=$((width - ${#left} - length))
        if [[ "$visible" != *"$input" || $((${#left} - right)) -lt -1 || $((${#left} - right)) -gt 1 ]]; then
            property_failure 'text was not centered on its terminal row'
            return 1
        fi
    done
}
