#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    source_lib text
}

@test "wrap_text prints dash-prefixed words literally on intermediate and final lines" {
    local text
    for text in -n -e -E; do
        assert_equal "$text" "$(wrap_text "$text" 40)"
    done
    assert_equal $'-n\nword\n-e' "$(wrap_text '-n word -e' 4)"
    assert_equal $'one two\nthree' "$(wrap_text 'one two three' 7)"
}

@test "random_choice prints its selected value literally" {
    local text
    for text in -n -e -E ordinary; do
        assert_equal "$text" "$(random_choice "$text")"
    done
}
