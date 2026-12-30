#!/usr/bin/env python3
"""Turns a drawing on white paper into a cropped transparent sprite.

usage: cutout.py source.jpg assets/name.png
"""
import sys

from PIL import Image, ImageChops, ImageFilter

source, target = sys.argv[1:]
image = Image.open(source).convert("RGB")
r, g, b = image.split()
darkest = ImageChops.darker(ImageChops.darker(r, g), b)
alpha = darkest.point(lambda v: 255 if v < 222 else 0)
# Drop specks and stray hairlines left around the drawing.
alpha = alpha.filter(ImageFilter.MedianFilter(5))
# Keep the drawing only: erase blobs under 1% of the largest one.
width, height = alpha.size
pixels = alpha.load()
seen = bytearray(width * height)
blobs = []
for y in range(height):
    for x in range(width):
        if not pixels[x, y] or seen[y * width + x]:
            continue
        seen[y * width + x] = 1
        blob, stack = [], [(x, y)]
        while stack:
            cx, cy = stack.pop()
            blob.append((cx, cy))
            for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                if 0 <= nx < width and 0 <= ny < height and pixels[nx, ny] and not seen[ny * width + nx]:
                    seen[ny * width + nx] = 1
                    stack.append((nx, ny))
        blobs.append(blob)
largest = max(len(blob) for blob in blobs)
for blob in blobs:
    if len(blob) < largest * 0.01:
        for point in blob:
            pixels[point] = 0
result = image.convert("RGBA")
result.putalpha(alpha)
result = result.crop(alpha.getbbox())
result.thumbnail((640, 640), Image.LANCZOS)
result.save(target, optimize=True)
print(target, result.size)
