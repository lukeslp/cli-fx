setup_headless_cli() {
    export BASH_ENV="$CLIFX_ROOT/tests/helpers/headless_cli.bash"
    export TERM=xterm-256color COLUMNS=40 LINES=12 CLIFX_SPEED_MULT=1
    export OLLAMA_URL=http://127.0.0.1:1
    unset CLIFX_MAX_WIDTH CLIFX_MAX_HEIGHT CLIFX_TEST_SLEEP_LOG

    # Use the real entry point and modules without repeatedly scanning the
    # bundled animations. The list contract test runs against the full tree.
    FIXTURE="$BATS_TEST_TMPDIR/clifx"
    mkdir -p "$FIXTURE/ascii-animations"
    cp "$CLIFX_ROOT/clifx" "$FIXTURE/clifx"
    ln -s "$CLIFX_ROOT/lib" "$CLIFX_ROOT/scripts" "$CLIFX_ROOT/theme" "$FIXTURE/"
    CLI="$FIXTURE/clifx"
}

capture_cli() {
    local command="$1"
    shift
    "$command" "$@" > "$BATS_TEST_TMPDIR/stdout" 2> "$BATS_TEST_TMPDIR/stderr"
}

assert_cli_ok() {
    if [ "$status" -ne 0 ] || [ -s "$BATS_TEST_TMPDIR/stderr" ]; then
        printf 'exit status: %s\n' "$status" >&2
        cat "$BATS_TEST_TMPDIR/stderr" >&2
        return 1
    fi
}
