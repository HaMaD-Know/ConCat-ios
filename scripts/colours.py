#!/usr/bin/env python3
"""colours.py SCREENSHOT.png: fails unless the picture is showing.

tests/upright.mp4 is a test card with every hue in it, where the app around it
is grey with a little green and blue. So a preview that came out black, or in
one colour, leaves the screenshot short of hues. Plain Python: a Mac in CI has
no imaging library.
"""
import struct
import sys
import zlib


def pixels(path):
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", "not a PNG"
    at, packed = 8, b""
    while at < len(data):
        size, kind = struct.unpack(">I4s", data[at : at + 8])
        body = data[at + 8 : at + 8 + size]
        if kind == b"IHDR":
            width, height, depth, colour, _, _, interlace = struct.unpack(">IIBBBBB", body)
        elif kind == b"IDAT":
            packed += body
        at += size + 12
    assert depth in (8, 16) and colour in (2, 6) and not interlace, "an unexpected kind of PNG"
    step = (3 if colour == 2 else 4) * depth // 8
    raw, row, last = zlib.decompress(packed), width * step, bytearray(width * step)
    for y in range(height):
        start = y * (row + 1)
        how, line = raw[start], bytearray(raw[start + 1 : start + 1 + row])
        for i in range(row) if how else ():
            left = line[i - step] if i >= step else 0
            up = last[i]
            if how == 1:
                guess = left
            elif how == 2:
                guess = up
            elif how == 3:
                guess = (left + up) // 2
            else:
                corner = last[i - step] if i >= step else 0
                p = left + up - corner
                guess = min((left, up, corner), key=lambda v: abs(p - v))
            line[i] = (line[i] + guess) & 255
        last = line
        if y % 6 == 0:
            for x in range(0, row, step * 6):
                yield line[x], line[x + depth // 8], line[x + depth // 4]


seen, total = [0] * 6, 0
for r, g, b in pixels(sys.argv[1]):
    total += 1
    high, low = max(r, g, b), min(r, g, b)
    if high < 90 or high - low < high * 0.5:
        continue
    span = high - low
    hue = ((g - b) / span) % 6 if high == r else (b - r) / span + 2 if high == g else (r - g) / span + 4
    seen[int(hue + 0.5) % 6] += 1
names = ["red", "yellow", "green", "cyan", "blue", "magenta"]
print(", ".join(f"{name} {100 * n / total:.1f}%" for name, n in zip(names, seen)))
if sum(n > total * 0.004 for n in seen) < 5:
    sys.exit("the clip's picture is not on the screen")
