#!/usr/bin/env bats

load helpers/setup
load helpers/terminal_assertions

setup() {
    source_lib style
}

@test "color_256 finds exact cube and grayscale palette entries" {
    assert_equal 59 "$(color_256 95 95 95)"
    assert_equal 108 "$(color_256 135 175 135)"
    assert_equal 232 "$(color_256 8 8 8)"
    assert_equal 244 "$(color_256 128 128 128)"
    assert_equal 255 "$(color_256 238 238 238)"
    assert_equal 16 "$(color_256 0 0 0)"
    assert_equal 231 "$(color_256 255 255 255)"
}

@test "color_256 picks the nearest RGB match across the cube and gray ramp" {
    assert_equal 59 "$(color_256 94 95 96)"
    assert_equal 244 "$(color_256 126 128 130)"
    assert_equal 22 "$(color_256 47 95 0)"
    assert_equal 58 "$(color_256 48 95 0)"
    assert_equal 208 "$(color_256 255 128 0)"
    assert_equal 214 "$(color_256 255 175 0)"
}
