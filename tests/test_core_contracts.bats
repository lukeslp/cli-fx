#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

@test "sleep_ms: sends the documented percentage of the delay to sleep" {
    sleep() { printf '%s' "$1"; }
    assert_equal 0.500 "$(CLIFX_SPEED_MULT=50 sleep_ms 1000)"
    assert_equal 2.000 "$(CLIFX_SPEED_MULT=200 sleep_ms 1000)"
    assert_equal 1.234 "$(CLIFX_SPEED_MULT=100 sleep_ms 1234)"
    assert_equal 0.001 "$(CLIFX_SPEED_MULT=1 sleep_ms 0)"
}

@test "source_lib: a fresh Bash can load the library modules and case-conversion fallbacks" {
    # On macOS this exercises Bash 3.2 directly, including the guards around
    # newer syntax. POSIX mode would not emulate an older Bash release.
    run /bin/bash -c '
        set -e
        source "$1/lib/core.sh"
        source_lib style terminal text animation progress box divider corruption ascii
        source_theme default
        trap - EXIT
        for fn in fg move_cursor wrap_text sweep_down progress_bar draw_panel divider             glitch_wash play_frames; do
            declare -F "$fn" >/dev/null
        done
        test "$(to_lower HELLO)" = hello
        test "$(to_upper hello)" = HELLO
    ' _ "$CLIFX_ROOT"
    [ "$status" -eq 0 ]
}

@test "random_int: seeded draws cover signed bounds and the singleton range" {
    local seed=1709 sample index value bucket
    local -a counts=(0 0 0 0 0)
    RANDOM=$seed
    sample="$BATS_TEST_TMPDIR/draws"
    for ((index=0; index<400; index++)); do random_int -2 2; done > "$sample"
    while IFS= read -r value; do
        if ! [[ "$value" =~ ^-?[0-9]+$ ]] || (( value < -2 || value > 2 )); then
            printf 'seed=%s random_int(-2, 2) returned %q\n' "$seed" "$value" >&2
            return 1
        fi
        bucket=$((value + 2))
        counts[$bucket]=$((counts[bucket] + 1))
    done < "$sample"

    # Broad sanity bounds detect a stuck or strongly biased generator.
    for ((bucket=0; bucket<5; bucket++)); do
        if (( counts[bucket] < 40 || counts[bucket] > 120 )); then
            printf 'seed=%s random_int(-2, 2), value=%s, counts=(%s)\n' \
                "$seed" "$((bucket - 2))" "${counts[*]}" >&2
            return 1
        fi
    done

    for ((index=0; index<250; index++)); do random_int 7 7; done > "$sample"
    if [ "$(wc -l < "$sample")" -ne 250 ]; then
        printf 'seed=%s random_int(7, 7) did not emit 250 draws\n' "$seed" >&2
        return 1
    fi
    while IFS= read -r value; do
        if [ "$value" != 7 ]; then
            printf 'seed=%s random_int(7, 7) returned %q\n' "$seed" "$value" >&2
            return 1
        fi
    done < "$sample"
}

@test "random_choice: seeded draws span every choice without splitting arguments" {
    local seed=4021 index value alpha=0 spaced=0 glob=0
    local sample="$BATS_TEST_TMPDIR/choices"
    RANDOM=$seed
    for ((index=0; index<360; index++)); do
        random_choice alpha 'two words' '*'
    done > "$sample"
    while IFS= read -r value; do
        case "$value" in
            alpha) alpha=$((alpha + 1)) ;;
            'two words') spaced=$((spaced + 1)) ;;
            '*') glob=$((glob + 1)) ;;
            *)
                printf 'seed=%s random_choice(alpha, two words, *) returned %q\n' "$seed" "$value" >&2
                return 1
                ;;
        esac
    done < "$sample"
    for value in "$alpha" "$spaced" "$glob"; do
        if (( value < 60 || value > 180 )); then
            printf 'seed=%s random_choice(alpha, two words, *) counts=(%s %s %s)\n' \
                "$seed" "$alpha" "$spaced" "$glob" >&2
            return 1
        fi
    done

    for ((index=0; index<250; index++)); do random_choice 'two words'; done > "$sample"
    if [ "$(wc -l < "$sample")" -ne 250 ]; then
        printf 'seed=%s random_choice(two words) did not emit 250 draws\n' "$seed" >&2
        return 1
    fi
    while IFS= read -r value; do
        if [ "$value" != 'two words' ]; then
            printf 'seed=%s random_choice(two words) returned %q\n' "$seed" "$value" >&2
            return 1
        fi
    done < "$sample"
}
