# The width and character assertions in the suites that load this file count
# characters, which bash only does in a UTF-8 locale (in the C locale
# ${#text} counts bytes and a box-drawing character counts as three).
for _clifx_locale in en_US.UTF-8 C.UTF-8; do
    if locale -a 2>/dev/null | grep -qx "$_clifx_locale"; then
        export LC_ALL="$_clifx_locale"
        break
    fi
done
unset _clifx_locale

# Use a literal ESC so the expression works with BSD and GNU sed.
visible_text() {
    if [[ "$1" != *$'\033['* ]]; then
        printf '%s' "$1"
        return
    fi
    # BSD sed rejects these byte ranges in a UTF-8 locale, so strip in the C locale.
    printf '%s' "$1" | LC_ALL=C sed -E $'s/\033\\[[0-?]*[ -/]*[@-~]//g'
}

assert_equal() {
    if [ "$1" != "$2" ]; then
        printf 'expected %q, got %q\n' "$1" "$2" >&2
        return 1
    fi
}

assert_terminal_restored() {
    local text="$1" hide=$'\033[?25l' show=$'\033[?25h'
    local hidden=0 reversed=0
    if [[ "$text" == *"$hide"* && "$text" != *"$show" ]]; then
        echo 'output hid the cursor and did not end with show-cursor' >&2
        return 1
    fi
    # Cleanup traps may emit an extra show/normal sequence as a safety reset.
    while [[ "$text" == *$'\033[?'* ]]; do
        text=${text#*$'\033[?'}
        case "$text" in
            25l*) hidden=$((hidden + 1)) ;;
            25h*) if (( hidden > 0 )); then hidden=$((hidden - 1)); fi ;;
            5h*) reversed=$((reversed + 1)) ;;
            5l*) if (( reversed > 0 )); then reversed=$((reversed - 1)); fi ;;
        esac
    done
    if (( hidden || reversed )); then
        printf 'unmatched terminal sequences: hide=%s reverse=%s\n' "$hidden" "$reversed" >&2
        return 1
    fi
}
