#!/usr/bin/env python3
"""Generate procedural animations; use --replacements for the legacy filenames."""

import argparse
import math
import os

ANIM_DIR = os.path.join(os.path.dirname(__file__), '..', 'ascii-animations')


def write_anim(name, frames):
    path = os.path.join(ANIM_DIR, f'{name}.txt')
    with open(path, 'w') as f:
        for i, frame in enumerate(frames, 1):
            f.write(f'--- Frame {i} ---\n')
            if i == len(frames):
                frame = frame.rstrip('\n')
            f.write(frame)
            if not frame.endswith('\n'):
                f.write('\n')
    print(f'  {name}.txt: {len(frames)} frames')


def gen_mini_spinner(name='mini-spinner', width=20, height=10):
    """Generate a rotating spoke wheel, with 12 frames."""
    W, H = width, height
    radius = 3.5 * min(W / 20, H / 10)
    frames = []
    chars = '|/-\\'
    dots = '⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'

    for t in range(12):
        lines = []
        cx, cy = W // 2, H // 2
        angle = t * (2 * math.pi / 12)

        grid = [[' '] * W for _ in range(H)]

        # Draw circle
        points = max(60, int(60 * radius / 3.5))
        for a in range(points):
            aa = a * (2 * math.pi / points)
            r = radius
            x = int(cx + r * math.cos(aa))
            y = int(cy + r * math.sin(aa) * 0.5)
            if 0 <= x < W and 0 <= y < H:
                grid[y][x] = '.'

        # Draw rotating spokes
        for spoke in range(3):
            sa = angle + spoke * (2 * math.pi / 3)
            for d in range(1, int(radius) + 1):
                x = int(cx + d * math.cos(sa))
                y = int(cy + d * math.sin(sa) * 0.5)
                if 0 <= x < W and 0 <= y < H:
                    grid[y][x] = '░' if d < int(radius) else '▒'

        # Center hub
        grid[cy][cx] = '◉'

        lines = [''.join(row).rstrip() for row in grid]
        frames.append('\n'.join(lines))

    write_anim(name, frames)


def gen_mini_cube(name='mini-cube', width=30, height=16):
    """Generate a rotating wireframe cube, with 24 frames."""
    W, H = width, height
    frames = []

    # 3D cube vertices
    verts = [
        (-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1),
        (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1),
    ]
    edges = [
        (0,1),(1,2),(2,3),(3,0),  # back
        (4,5),(5,6),(6,7),(7,4),  # front
        (0,4),(1,5),(2,6),(3,7),  # connectors
    ]

    for t in range(24):
        angle_y = t * (2 * math.pi / 24)
        angle_x = t * (2 * math.pi / 48)

        # Rotate and project
        def project(v):
            x, y, z = v
            # Rotate Y
            x2 = x * math.cos(angle_y) - z * math.sin(angle_y)
            z2 = x * math.sin(angle_y) + z * math.cos(angle_y)
            # Rotate X
            y2 = y * math.cos(angle_x) - z2 * math.sin(angle_x)
            z3 = y * math.sin(angle_x) + z2 * math.cos(angle_x)
            # Perspective
            scale = 5.0 / (3.0 + z3)
            sx = int(W // 2 + x2 * scale * 6 * (W / 30))
            sy = int(H // 2 + y2 * scale * 3 * (H / 16))
            return sx, sy, z3

        grid = [[' '] * W for _ in range(H)]

        projected = [project(v) for v in verts]

        # Draw edges using Bresenham-lite
        for a, b in edges:
            x0, y0, z0 = projected[a]
            x1, y1, z1 = projected[b]
            steps = max(abs(x1 - x0), abs(y1 - y0), 1)
            avg_z = (z0 + z1) / 2
            ch = '█' if avg_z > 0 else '░'
            for s in range(steps + 1):
                frac = s / steps if steps > 0 else 0
                x = int(x0 + (x1 - x0) * frac)
                y = int(y0 + (y1 - y0) * frac)
                if 0 <= x < W and 0 <= y < H:
                    grid[y][x] = ch

        # Draw vertices
        for sx, sy, sz in projected:
            if 0 <= sx < W and 0 <= sy < H:
                grid[sy][sx] = '◆' if sz > 0 else '◇'

        lines = [''.join(row).rstrip() for row in grid]
        frames.append('\n'.join(lines))

    write_anim(name, frames)


def gen_mini_wave(name='mini-wave', width=36, height=14):
    """Generate overlapping sine waves, with 16 frames."""
    W, H = width, height
    frames = []

    for t in range(16):
        grid = [[' '] * W for _ in range(H)]
        phase = t * (2 * math.pi / 16)

        for x in range(W):
            # Two overlapping waves
            y1 = int(H // 2 + 4 * (H / 14) * math.sin(x * (36 / W) * 0.3 + phase))
            y2 = int(H // 2 + 3 * (H / 14) * math.sin(x * (36 / W) * 0.2 - phase * 0.7))

            if 0 <= y1 < H:
                grid[y1][x] = '█'
            if 0 <= y2 < H:
                existing = grid[y2][x]
                grid[y2][x] = '▓' if existing == '█' else '░'

            # Fill below wave 1
            for y in range(y1 + 1, H):
                if 0 <= y < H and grid[y][x] == ' ':
                    grid[y][x] = '·'

        lines = [''.join(row).rstrip() for row in grid]
        frames.append('\n'.join(lines))

    write_anim(name, frames)


def gen_mini_spiral(name='mini-spiral', width=30, height=16):
    """Generate a procedural spiral pattern, with 20 frames."""
    W, H = width, height
    frames = []
    chars = ' ·░▒▓█'

    for t in range(20):
        grid = [[' '] * W for _ in range(H)]
        cx, cy = W / 2, H / 2
        phase = t * (2 * math.pi / 20)

        for y in range(H):
            for x in range(W):
                dx = (x - cx) / (W / 2)
                dy = (y - cy) / (H / 2) * 2  # aspect ratio correction
                dist = math.sqrt(dx * dx + dy * dy)
                angle = math.atan2(dy, dx)

                val = math.sin(dist * 6 - phase + angle * 2)
                idx = int((val + 1) / 2 * (len(chars) - 1))
                idx = max(0, min(len(chars) - 1, idx))

                if dist < 1.1:
                    grid[y][x] = chars[idx]

        lines = [''.join(row).rstrip() for row in grid]
        frames.append('\n'.join(lines))

    write_anim(name, frames)


def gen_mini_pulse(name='mini-pulse', width=30, height=16):
    """Generate expanding and contracting rings, with 16 frames."""
    W, H = width, height
    frames = []

    for t in range(16):
        grid = [[' '] * W for _ in range(H)]
        cx, cy = W / 2, H / 2
        phase = t * (2 * math.pi / 16)

        for ring in range(4):
            r = 1.5 + ring * 1.8 + 0.8 * math.sin(phase + ring * 0.8)
            points = max(20, int(r * 12)) * max(1, math.ceil(min(W / 30, H / 16)))
            for p in range(points):
                a = p * (2 * math.pi / points)
                x = int(cx + r * math.cos(a) * 2 * (W / 30))
                y = int(cy + r * math.sin(a) * (H / 16))
                if 0 <= x < W and 0 <= y < H:
                    depth = (ring + 1) / 4
                    if depth > 0.75:
                        grid[y][x] = '█'
                    elif depth > 0.5:
                        grid[y][x] = '▓'
                    elif depth > 0.25:
                        grid[y][x] = '░'
                    else:
                        grid[y][x] = '·'

        # Center dot
        if 0 <= int(cy) < H and 0 <= int(cx) < W:
            grid[int(cy)][int(cx)] = '◉'

        lines = [''.join(row).rstrip() for row in grid]
        frames.append('\n'.join(lines))

    write_anim(name, frames)


def gen_mini_matrix():
    """Falling characters — 36w x 18h, 20 frames."""
    import random
    random.seed(42)  # deterministic

    W, H = 36, 18
    num_drops = 8

    # Initialize drops
    drops = []
    for _ in range(num_drops):
        drops.append({
            'x': random.randint(0, W - 1),
            'y': random.randint(-H, 0),
            'speed': random.randint(1, 2),
            'length': random.randint(4, 8),
            'chars': [random.choice('01アイウエオカキクケコ░▒▓') for _ in range(10)]
        })

    frames = []
    for t in range(20):
        grid = [[' '] * W for _ in range(H)]

        for drop in drops:
            head_y = drop['y']
            for i in range(drop['length']):
                y = head_y - i
                if 0 <= y < H and 0 <= drop['x'] < W:
                    if i == 0:
                        grid[y][drop['x']] = '█'
                    elif i < 2:
                        grid[y][drop['x']] = '▓'
                    elif i < 4:
                        grid[y][drop['x']] = '░'
                    else:
                        grid[y][drop['x']] = '·'

            drop['y'] += drop['speed']
            if drop['y'] - drop['length'] > H:
                drop['y'] = random.randint(-6, -1)
                drop['x'] = random.randint(0, W - 1)
                drop['length'] = random.randint(4, 8)

        lines = [''.join(row).rstrip() for row in grid]
        frames.append('\n'.join(lines))

    write_anim('mini-rain', frames)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--replacements', action='store_true',
                        help='generate original patterns for the eight legacy animation filenames')
    args = parser.parse_args()
    if args.replacements:
        # These patterns use only the procedural geometry above, with no input assets.
        # Retain legacy filenames so existing play commands continue to resolve.
        gen_mini_spinner('gears', 100, 51)
        gen_mini_pulse('ironman', 100, 51)
        gen_mini_cube('cube', 100, 51)
        gen_mini_cube('cube-alt', 160, 81)
        gen_mini_wave('bauhaus', 100, 51)
        gen_mini_spiral('spiral', 160, 81)
        gen_mini_cube('mini-smallcube', 40, 21)
        gen_mini_spiral('mini-smallspiral', 40, 21)
    else:
        print('Generating compact animations...')
        gen_mini_spinner()
        gen_mini_cube()
        gen_mini_wave()
        gen_mini_spiral()
        gen_mini_pulse()
        gen_mini_matrix()
    print('Done.')
