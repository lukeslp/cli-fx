#!/usr/bin/env bats

load helpers/setup

@test "GIF extractors use a default for zero-delay frames and keep positive delays" {
    run python3 -B - "$CLIFX_ROOT" <<'PY'
from io import BytesIO
from pathlib import Path
import runpy
import sys
from types import SimpleNamespace
from unittest.mock import patch

class Gif:
    size = (2, 2)

    def __init__(self, durations):
        self.durations = durations
        self.seek(0)

    def convert(self, mode):
        return self

    def tell(self):
        return self.index

    def seek(self, index):
        if index >= len(self.durations):
            raise EOFError
        self.index = index
        delay = self.durations[index]
        self.info = {} if delay is None else {'duration': delay}

root = Path(sys.argv[1])
for tool, extra in [('gif2term', ()), ('gif2term_hd', ((0, 0, 0),))]:
    for durations, expected in [([0], 10), ([None], 10), ([0, 50], 13), ([50], 20)]:
        # Use the actual 2x2 GIF when Pillow is installed. Otherwise feed its
        # decoded frame metadata to the real extraction loop.
        try:
            from PIL import Image
        except ImportError:
            gif = Gif(durations)
            image = SimpleNamespace(Image=Gif, open=lambda path: gif, new=lambda *args: gif,
                                    alpha_composite=lambda bg, frame: frame)
            with patch.dict(sys.modules, {'PIL': SimpleNamespace(Image=image)}):
                extract = runpy.run_path(str(root / 'tools' / f'{tool}.py'))['extract_frames_gif']
            frames, fps = extract(BytesIO(), None, *extra)
        else:
            buf = BytesIO()
            images = [Image.new('RGB', (2, 2), (i * 255, 0, 0)) for i in range(len(durations))]
            options = {} if durations == [None] else {'duration': durations if len(images) > 1 else durations[0]}
            images[0].save(buf, format='GIF', disposal=2, save_all=True, append_images=images[1:], **options)
            buf.seek(0)
            extract = runpy.run_path(str(root / 'tools' / f'{tool}.py'))['extract_frames_gif']
            frames, fps = extract(buf, None, *extra)
        assert len(frames) == len(durations) and fps == expected, (tool, durations, len(frames), fps)
PY
    if [ "$status" -ne 0 ]; then
        printf '%s\n' "$output" >&2
        return 1
    fi
}
