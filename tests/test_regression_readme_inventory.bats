#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
}

@test "clifx list: effects, voices and animation names match the README tables" {
    local readme="$CLIFX_ROOT/README.md" expected actual listing failed=0
    # The README sizes are columns. In the C locale `clifx list` counts bytes
    # (a 30-column frame of 3-byte box characters reports 90), so ask for UTF-8.
    local utf8=en_US.UTF-8
    locale -a 2>/dev/null | grep -qx "$utf8" || utf8=C.UTF-8
    locale -a 2>/dev/null | grep -qx "$utf8" || skip "no UTF-8 locale installed"
    LC_ALL=$utf8 run capture_cli "$CLIFX_ROOT/clifx" list
    assert_cli_ok
    listing=$(visible_text "$(cat "$BATS_TEST_TMPDIR/stdout")")
    expected=$(awk -F '`' '
        /^## All Effects$/ { effects = 1; next }
        /^## Module Reference$/ { effects = 0 }
        effects && /^\| (Core|Corruption|Spatial|Theater|Atmosphere|Voices) / {
            category = ($1 ~ /Voices/ ? "Voices" : "Effects")
            for (i = 2; i <= NF; i += 2) print category, $i
        }
        /^\| `[^|]+` \| [0-9]+x[0-9]+ \|/ { print "Animations", $2 }
    ' "$readme" | LC_ALL=C sort)
    # play/convert are command names in All Effects. Their own suites exercise them.
    actual=$(printf '%s\n' "$listing" | awk '
        /^  (Effects|Voices|Animations)$/ { category = $1 }
        /^    [a-z]/ { print category, $1 }
    ' | LC_ALL=C sort)
    [ -n "$expected" ]
    diff -u -L README -L 'clifx list' <(printf '%s\n' "$expected") \
        <(printf '%s\n' "$actual") || failed=1

    # Compare reported frame counts and sizes for the documented animations.
    awk -F ' *[|] *' '
        /^\| `[^|]+` \| [0-9]+x[0-9]+ \|/ {
            gsub(/`/, "", $2)
            print $2, $4 "f", $3
        }
    ' "$readme" > "$BATS_TEST_TMPDIR/animation-metadata"
    printf '%s\n' "$listing" | awk '
        NR == FNR { expected[$1] = $2 " " $3; next }
        /^  Animations$/ { animations = 1 }
        animations && /^    [a-z]/ && $1 in expected && $2 " " $3 != expected[$1] {
            print $1 ": README says " expected[$1] ", list says " $2 " " $3
            mismatches++
        }
        END { exit (mismatches > 0) }
    ' "$BATS_TEST_TMPDIR/animation-metadata" - || failed=1
    return "$failed"
}
