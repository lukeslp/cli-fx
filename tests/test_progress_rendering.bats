#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    source_lib style progress
    sleep() { :; }
}

@test "progress_bar: empty, full and zero-width bars render their percentage" {
    assert_equal '  [░░░░]   0%' "$(visible_text "$(progress_bar 0 10 4)")"
    assert_equal '  [████] 100%' "$(visible_text "$(progress_bar 10 10 4)")"
    assert_equal '  []  50%' "$(visible_text "$(progress_bar 5 10 0)")"
}

@test "checklist_item and install_line: render the status marks and item text" {
    local item
    assert_equal '  [✓] Dependencies installed' \
        "$(visible_text "$(checklist_item 'Dependencies installed' done)")"
    assert_equal '  [✗] Health check' "$(visible_text "$(checklist_item 'Health check' fail)")"
    item=$(visible_text "$(install_line 'express@4.18.2')")
    [[ "$item" == *'installing express@4.18.2'*✓* ]]
}

@test "spinner: runs the supplied command with its arguments and returns its exit status" {
    job() { printf 'job received <%s>\n' "$1"; return "$2"; }
    run spinner 'Compiling assets' job 'two words' 0
    [ "$status" -eq 0 ]
    [[ "$output" == *'job received <two words>'*✓*'Compiling assets'* ]]

    run spinner 'Compiling assets' job 'two words' 7
    [ "$status" -eq 7 ]
    [[ "$output" == *'job received <two words>'*✗*'Compiling assets'* ]]
}

@test "fake_progress: completes the indicated task" {
    local result
    result=$(fake_progress 'Loading configuration' 400)
    [[ "$result" == *'Loading configuration.'*' done' ]]
}
