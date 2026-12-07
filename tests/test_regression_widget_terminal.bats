#!/usr/bin/env bats

load helpers/setup
load helpers/cli
load helpers/terminal_assertions

setup() {
    setup_headless_cli
}

check_widget_terminal() {
    run python3 -B - "$1" "$CLI" "$CLIFX_ROOT" <<'PY'
import os
import select
import signal
import subprocess
import sys
import time

try:
    import pty
    import termios
    master, slave = pty.openpty()
except (ImportError, OSError) as exc:
    print(f'pseudo-terminal unavailable: {exc}')
    sys.exit(77)

mode, cli, root = sys.argv[1:]
command = [cli, 'interactive', 'counter']
marker = b'q to quit'
if mode == 'exit':
    command = ['bash', '-eu', '-c', '''
        source "$1/lib/core.sh"
        source_lib style terminal interactive
        update() { return 0; }
        draw() { printf 'callback exit\n'; exit 7; }
        iloop_run update draw
    ''', 'widget-test', root]
    marker = b'callback exit'

def terminal_settings():
    settings = termios.tcgetattr(slave)
    # macOS sets PENDIN when switching back to canonical input.
    settings[3] &= ~getattr(termios, 'PENDIN', 0)
    return settings

before = terminal_settings()
expected = {'INT': 130, 'TERM': 143, 'quit': 0, 'exit': 7}[mode]
with subprocess.Popen(command, stdin=slave, stdout=slave, stderr=slave) as child:
    try:
        raw = b''
        deadline = time.monotonic() + 8
        while marker not in raw:
            ready, _, _ = select.select([master], [], [], max(0, deadline - time.monotonic()))
            assert ready, (mode, 'widget did not draw', raw)
            raw += os.read(master, 4096)

        if mode != 'exit':
            assert not termios.tcgetattr(slave)[3] & (termios.ECHO | termios.ICANON)
            if mode == 'quit':
                os.write(master, b'q')
            else:
                child.send_signal(getattr(signal, 'SIG' + mode))

        status = child.wait(timeout=8)
        while select.select([master], [], [], 0)[0]:
            raw += os.read(master, 4096)
        assert terminal_settings() == before, (mode, 'stty settings were not restored', status)
        assert status == expected, (mode, 'exit status', status, expected)
        sys.stdout.write(raw.decode('utf-8'))
    finally:
        if child.poll() is None:
            child.kill()
        os.close(slave)
        os.close(master)
PY
    if [ "$status" -eq 77 ]; then
        skip "$output"
    fi
    if [ "$status" -ne 0 ]; then
        printf '%s\n' "$output" >&2
        return 1
    fi
    [[ "$output" == *$'\033[?25l'* ]]
    assert_terminal_restored "$output"
}

@test "interactive counter restores terminal settings and exits 130 on SIGINT" {
    check_widget_terminal INT
}

@test "interactive widgets restore the terminal on termination and callback exit" {
    check_widget_terminal quit
    check_widget_terminal exit
    check_widget_terminal TERM
}
