#!/usr/bin/env python3
"""Generate AppIcon1024.png (1024x1024, no alpha) with only the stdlib.

Draws a purple-pink gradient, a black Dynamic Island pill at the top and
three white slider rows. The PNG is generated at build time so no binary
needs to live in the repository.

Usage:
    python3 scripts/make_icon.py [output_path]

Without an argument it writes into the asset catalog appiconset (legacy
behaviour). The Xcode pre-build script passes "${SRCROOT}/AppIcon1024.png"
so the post-build script can copy that exact file into the .app bundle,
next to the CFBundleIcons entry declared in Info.plist.
"""
import os
import struct
import sys
import zlib

SIZE = 1024


def lerp(a, b, t):
    return int(a + (b - a) * t)


def pixel(x, y):
    # Diagonal gradient: deep blue -> purple -> pink.
    t = (x + y) / (2 * SIZE)
    if t < 0.5:
        r = lerp(26, 115, t * 2)
        g = lerp(26, 51, t * 2)
        b = lerp(89, 191, t * 2)
    else:
        r = lerp(115, 242, (t - 0.5) * 2)
        g = lerp(51, 89, (t - 0.5) * 2)
        b = lerp(191, 140, (t - 0.5) * 2)

    # Black Dynamic Island pill near the top, centered.
    pill_cx, pill_cy = SIZE // 2, 210
    pill_half_w, pill_half_h = 300, 72
    dx = abs(x - pill_cx)
    dy = abs(y - pill_cy)
    if dy <= pill_half_h and dx <= pill_half_w - pill_half_h + (pill_half_h - dy):
        # Pink music dot inside the pill.
        if (x - (pill_cx - 190)) ** 2 + (y - pill_cy) ** 2 <= 34 ** 2:
            return (250, 89, 140)
        # Small green charge dot.
        if (x - (pill_cx + 200)) ** 2 + (y - pill_cy) ** 2 <= 26 ** 2:
            return (52, 199, 89)
        return (0, 0, 0)

    # Three white slider rows.
    for row, cy in enumerate((470, 640, 810)):
        knob_x = (330, 690, 470)[row]
        if abs(y - cy) <= 16 and 190 <= x <= 834:
            return (255, 255, 255)
        if (x - knob_x) ** 2 + (y - cy) ** 2 <= 58 ** 2:
            return (255, 255, 255)

    return (r, g, b)


def main():
    if len(sys.argv) > 1:
        out_path = sys.argv[1]
    else:
        out_dir = os.path.join(
            os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
            "Sources", "Assets.xcassets", "AppIcon.appiconset",
        )
        out_path = os.path.join(out_dir, "AppIcon1024.png")
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)

    raw = bytearray()
    for y in range(SIZE):
        raw.append(0)  # filter: none
        for x in range(SIZE):
            raw.extend(pixel(x, y))

    def chunk(tag, data):
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    # Colour type 2 = truecolour RGB, i.e. no alpha channel.
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")

    with open(out_path, "wb") as fh:
        fh.write(png)
    print(f"Wrote {out_path} ({len(png)} bytes)")


if __name__ == "__main__":
    main()
