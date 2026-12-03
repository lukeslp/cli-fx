#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    source_lib text ascii
}

fragment_words() {
    visible_text "$1" | awk '{ for (i=1; i<=NF; i++) print $i }'
}

@test "fragment voice renders all argument words with piped or file stdin" {
    setup_headless_cli
    printf 'stdin text\n' > "$BATS_TEST_TMPDIR/input"

    exec 8< "$BATS_TEST_TMPDIR/input"
    run capture_cli "$CLI" voice $'first\nlast' fragment <&8
    assert_cli_ok
    assert_equal $'first\nlast' "$(fragment_words "$(cat "$BATS_TEST_TMPDIR/stdout")")"
    local stdin_text
    IFS= read -r stdin_text <&8
    exec 8<&-
    assert_equal 'stdin text' "$stdin_text"

    printf 'stdin text\n' | capture_cli "$CLI" voice $'first\n\n*\tlast\n' fragment
    assert_equal $'first\n*\nlast' "$(fragment_words "$(cat "$BATS_TEST_TMPDIR/stdout")")"

    run capture_cli "$CLI" voice 'first last' fragment
    assert_cli_ok
    assert_equal $'first\nlast' "$(fragment_words "$(cat "$BATS_TEST_TMPDIR/stdout")")"
}

@test "render_art prints the final line of a pipe or file without a newline" {
    assert_equal $'first\nlast' "$(printf 'first\nlast' | render_art)"
    printf '%s' $'\n  \\last  ' > "$BATS_TEST_TMPDIR/art"
    assert_equal $'\n  \\last  ' "$(render_art < "$BATS_TEST_TMPDIR/art")"
    assert_equal $'first\nlast' "$(printf 'first\nlast\n' | render_art)"
    assert_equal $'first\nlast' "$(render_art $'first\nlast')"
}

@test "indent prints the final line of a pipe or file without a newline" {
    assert_equal $'  first\n  last' "$(printf 'first\nlast' | indent 2)"
    printf '%s' $'\n  \\last  ' > "$BATS_TEST_TMPDIR/text"
    assert_equal $'  \n    \\last  ' "$(indent 2 < "$BATS_TEST_TMPDIR/text")"
    assert_equal $'  first\n  last' "$(printf 'first\nlast\n' | indent 2)"
    assert_equal $'  first\n  last' "$(indent $'first\nlast' 2)"
}
