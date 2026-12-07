#!/usr/bin/env bats

load ../helpers/setup
load ../helpers/terminal_assertions

@test "projects enrichment lists only visible project directories" {
    export CLIFX_GAME_PROJECTS_DIR="$BATS_TEST_TMPDIR/work space"
    local enrich="$CLIFX_ROOT/game/engine/enrich.sh"
    mkdir -p "$CLIFX_GAME_PROJECTS_DIR"/{alpha,'beta project'}

    run bash "$enrich" run projects
    assert_equal 0 "$status"
    assert_equal 'alpha, beta project' "$output"

    touch "$CLIFX_GAME_PROJECTS_DIR"/{README.md,LICENSE,1intro.gif}
    mkdir "$CLIFX_GAME_PROJECTS_DIR"/{.hidden,node_modules,dist}
    run bash "$enrich" run projects
    assert_equal 0 "$status"
    assert_equal 'alpha, beta project' "$output"

    export CLIFX_GAME_PROJECTS_DIR="$BATS_TEST_TMPDIR/missing"
    run bash "$enrich" run projects
    assert_equal 0 "$status"
    assert_equal '(none)' "$output"
}
