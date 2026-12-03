#!/usr/bin/env bats

load helpers/setup

@test "GIF converters reject non-filenames and write documented names inside ascii-animations" {
    run python3 -B - "$CLIFX_ROOT" "$BATS_TEST_TMPDIR" <<'PY'
import contextlib
import io
import os
from pathlib import Path
import runpy
import sys
from types import SimpleNamespace
from unittest.mock import patch

root, tmp = map(Path, sys.argv[1:])
input_path = root / '1intro.gif'
with patch.dict(sys.modules, {'PIL': SimpleNamespace(Image=SimpleNamespace(Image=object))}):
    for tool, renderer in [('gif2term', 'frame_to_halfblock'),
                           ('gif2term_hd', 'frame_to_halfblock_hd')]:
        convert = runpy.run_path(str(root / 'tools' / f'{tool}.py'))['convert']
        anim_dir = tmp / tool / 'ascii-animations'
        before = set(tmp.rglob('*.txt'))
        with patch.dict(convert.__globals__, {
            'ANIM_DIR': str(anim_dir),
            'extract_frames_gif': lambda *args: ([SimpleNamespace(size=(2, 2))], 10),
            renderer: lambda *args, **kwargs: 'frame',
        }), contextlib.redirect_stdout(io.StringIO()):
            for name in (os.path.join(os.pardir, 'audit-sample'), str(tmp / 'absolute'),
                         'subdir/sample', r'subdir\sample', 'intro..old', '.', ''):
                err = io.StringIO()
                with contextlib.redirect_stderr(err):
                    status = convert(str(input_path), output_name=name, max_frames=1)
                assert status != 0 and 'output name' in err.getvalue().lower(), (tool, name, status)
            assert set(tmp.rglob('*.txt')) == before

            for name in ('intro', 'mini-smallcube'):
                assert convert(str(input_path), output_name=name, max_frames=1) == 0
                assert (anim_dir / f'{name}.txt').read_text() == '--- Frame 1 ---\nframe\n'
PY
    if [ "$status" -ne 0 ]; then
        printf '%s\n' "$output" >&2
        return 1
    fi
}
