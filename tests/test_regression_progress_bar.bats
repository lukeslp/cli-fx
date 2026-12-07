#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    source_lib style progress
}

@test "progress_bar: values outside the total still fit the requested bar width" {
    # The docstring specifies a width, but leaves out-of-range percentage
    # labels unspecified. Check the bar's width without prescribing a label.
    local current result bar failed=0
    for current in -5 15; do
        result=$(visible_text "$(progress_bar "$current" 10 4)")
        bar=${result#*[}
        bar=${bar%%]*}
        if [ "${#bar}" -ne 4 ]; then
            printf 'progress_bar %s 10 4 produced %s cells: %s\n' "$current" "${#bar}" "$bar" >&2
            failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}

@test "progress_bar: out-of-range and zero totals draw the expected cells" {
    local bar
    bar=$(visible_text "$(progress_bar -5 10 4)")
    assert_equal '  [░░░░]' "${bar%]*}]"
    bar=$(visible_text "$(progress_bar 15 10 4)")
    assert_equal '  [████]' "${bar%]*}]"

    run progress_bar 5 0 4
    [ "$status" -eq 0 ]
    assert_equal '  [░░░░]   0%' "$(visible_text "$output")"
}
