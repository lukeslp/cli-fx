# Sourced via BASH_ENV by the CLI and its child Bash scripts.
RANDOM=6301
unset SECONDS
SECONDS=0

sleep() {
    # Advance duration-based effects without waiting on the wall clock.
    SECONDS=$((SECONDS + 1))
    if [[ -n "${CLIFX_TEST_SLEEP_LOG:-}" ]]; then
        printf '%s\n' "$1" >> "$CLIFX_TEST_SLEEP_LOG"
    fi
}

curl() {
    echo 'unexpected curl in headless CLI test' >&2
    return 97
}
