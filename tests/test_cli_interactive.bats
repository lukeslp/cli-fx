#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
}

run_widget() {
    local keys="$1"
    shift
    run capture_cli timeout 3 "$CLI" interactive "$@" <<< "$keys"
    assert_cli_ok
    raw=$(cat "$BATS_TEST_TMPDIR/stdout")
    assert_terminal_restored "$raw"
}

@test "clifx interactive counter: arrows change the count and q exits" {
    run_widget $'\033[A\033[C\033[Bq' counter
    local numbers
    numbers=$(visible_text "$raw" | awk '/^ +[0-9]+$/ { print $1 }')
    assert_equal $'1\n2\n1' "$numbers"
}

@test "clifx interactive cursor: arrows move the chosen symbol and q exits" {
    run_widget $'\033[C\033[Aq' cursor '@'
    local text
    text=$(visible_text "$raw")
    [[ "$text" == *'@pos:  21,  6'*'@pos:  21,  5'* ]]
}

@test "clifx interactive paint: arrows move and space draws the chosen brush" {
    run_widget $'\033[C\033[A q' paint '@'
    [[ "$raw" == *$'\033[5;21H\033[38;5;'*'@'* ]]
    local text
    text=$(visible_text "$raw")
    [[ "$text" == *'@▮'* ]]
}

@test "clifx TUI: browses effects, voices and new animation files and sets speed and color" {
    printf '%s\n' '--- Frame 1 ---' X > "$FIXTURE/ascii-animations/mini-test.txt"
    run capture_cli timeout 3 "$CLI" <<< $'s\n2\nc\n2\n1\nb\n2\nb\n3\nb\nq'
    assert_cli_ok
    local text
    text=$(visible_text "$(cat "$BATS_TEST_TMPDIR/stdout")")
    [[ "$text" == *'speed: 50%'*'color: cyan'*'EFFECTS'*'VOICES'*'mini-test'*'goodbye.'* ]]
}

@test "clifx game: launches the narrative with an offline canned response" {
    mkdir "$FIXTURE/game"
    cp "$CLIFX_ROOT/game/clifx-game" "$FIXTURE/game/"
    ln -s "$CLIFX_ROOT/game/engine" "$CLIFX_ROOT/game/content" "$FIXTURE/game/"
    export CLIFX_GAME_NO_COLD_OPEN=1 CLIFX_GAME_PROVIDER=canned
    export CLIFX_GAME_PARSER=heuristic CLIFX_GAME_SEED=0
    export CLIFX_GAME_SCRIPT_INPUT='Hello there' CLIFX_GAME_MAX_TURNS=1
    run capture_cli timeout 5 "$CLI" game
    assert_cli_ok
    jq -e '.transcript | any(.who == "player" and .line == "Hello there")
        and ([.[] | select(.who == "entity")] | length == 2)' \
        "$FIXTURE/game/var/state.json" > /dev/null
}
