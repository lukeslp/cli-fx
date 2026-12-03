#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    source_lib text
}

@test "wrap_text: literal glob characters remain words regardless of files in the directory" {
    cd "$BATS_TEST_TMPDIR"
    touch alpha beta
    assert_equal $'x *\ny' "$(wrap_text 'x * y' 3)"
}

@test "wrap_text: question marks and bracket patterns stay literal and preserve noglob" {
    cd "$BATS_TEST_TMPDIR"
    touch a b

    set +f
    wrap_text 'x ? [ab] y' 4 > wrapped
    [[ "$-" != *f* ]] || return 1
    assert_equal $'x ?\n[ab]\ny' "$(cat wrapped)"

    set -f
    wrap_text '*' 4 > wrapped
    [[ "$-" == *f* ]] || return 1
    assert_equal '*' "$(cat wrapped)"
}
