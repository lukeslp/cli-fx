#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
    export CLIFX_TEST_PYTHON="$(command -v python3)"
    mkdir -p "$FIXTURE/tools" "$FIXTURE/bin" "$FIXTURE/python-stubs"
    cp "$CLIFX_ROOT/tools/gif2term.py" "$FIXTURE/tools/"
    export PYTHONPATH="$FIXTURE/python-stubs" PYTHONDONTWRITEBYTECODE=1
    # Import placeholder. None of these tests reaches Pillow image operations.
    printf 'Image = None\n' > "$PYTHONPATH/PIL.py"
}

stub_conversion() {
    export CLIFX_TEST_CONVERTER_ARGS="$CLIFX_ROOT/tests/helpers/converter_args.py"
    cat > "$FIXTURE/bin/python3" <<'EOF_PYTHON'
#!/usr/bin/env bash
exec "$CLIFX_TEST_PYTHON" "$CLIFX_TEST_CONVERTER_ARGS" "$@"
EOF_PYTHON
    chmod +x "$FIXTURE/bin/python3"
    export PATH="$FIXTURE/bin:$PATH"
}

@test "clifx convert: parses dimensions, output, preview, dithering, stretch and frame cap" {
    stub_conversion
    local expected=$'input=tiny clip.mp4\ndither=True\nfps_override=24\nheight=20\nmax_frames=60\noutput_name=intro\npreview=True\nstretch=True\nwidth=40'
    run capture_cli "$CLI" convert 'tiny clip.mp4' -w 40 -ht 20 -o intro \
        --preview --dither --stretch --max-frames 60 --fps 24
    assert_cli_ok
    assert_equal "$expected" "$(visible_text "$(cat "$BATS_TEST_TMPDIR/stdout")")"

    run capture_cli "$CLI" convert 'tiny clip.mp4' --width 40 --height 20 --output intro \
        --preview --dither --stretch --max-frames 60 --fps 24
    assert_cli_ok
    assert_equal "$expected" "$(visible_text "$(cat "$BATS_TEST_TMPDIR/stdout")")"
}

@test "clifx convert: defaults to a 60x22 box and preserves aspect ratio" {
    stub_conversion
    run capture_cli "$CLI" convert input.gif
    assert_cli_ok
    assert_equal \
        $'input=input.gif\ndither=False\nfps_override=None\nheight=22\nmax_frames=None\noutput_name=None\npreview=False\nstretch=False\nwidth=60' \
        "$(visible_text "$(cat "$BATS_TEST_TMPDIR/stdout")")"
}

@test "clifx convert: missing input file is named in a nonzero error" {
    local missing="$BATS_TEST_TMPDIR/missing.gif"
    run capture_cli "$CLI" convert "$missing"
    [ "$status" -ne 0 ]
    [[ "$(cat "$BATS_TEST_TMPDIR/stderr")" == *"File not found: $missing"* ]]
}
