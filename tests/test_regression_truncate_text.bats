#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    source_lib text
}

@test "truncate_text: a tiny limit still bounds the result when the default suffix cannot fit" {
    # The README does not specify how to shorten a suffix that cannot fit.
    # Check only the requested width limit.
    local width
    for width in 0 1 2; do
        run truncate_text abcdef "$width"
        if [ "$status" -ne 0 ] || [ "${#output}" -gt "$width" ]; then
            printf 'truncate_text abcdef %s: status=%s output=%q\n' "$width" "$status" "$output" >&2
            return 1
        fi
    done
}

@test "truncate_text: tiny limits return exactly the suffix prefix without errors" {
    run truncate_text abcdef 0
    [ "$status" -eq 0 ]
    assert_equal '' "$output"

    run truncate_text abcdef 2 '[cut]'
    [ "$status" -eq 0 ]
    assert_equal '[c' "$output"

    run truncate_text abcdef 3
    [ "$status" -eq 0 ]
    assert_equal '...' "$output"
}
