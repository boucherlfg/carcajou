#!/usr/bin/env python3
"""Draws the food and scenery sprites in the style of the owner's drawings:
flat colours, thick wobbly round-brush outlines, furry edges, loose strokes.

usage: draw_art.py            (writes assets/drawn/*.png)
"""
import math
import random
import zlib
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "drawn"
SCALE = 2  # supersampling


def shade(color, factor):
    return tuple(max(0, min(255, int(c * factor))) for c in color)


BROWN, DARK_BROWN = (138, 106, 54), (110, 66, 10)
GREEN, OLIVE, LEAF = (66, 110, 45), (50, 60, 28), (92, 132, 52)
GREY, DARK, BLACK = (150, 150, 152), (64, 64, 64), (12, 10, 8)
RED, BRICK, TAN = (165, 58, 42), (150, 84, 58), (196, 162, 108)
BLUE, GLASS, WHITE = (52, 98, 150), (150, 198, 214), (236, 236, 232)
YELLOW = (214, 166, 46)


class Sketch:
    """A canvas addressed in 0..1 coordinates, y going down."""

    def __init__(self, name, aspect, height=360):
        height = min(height, int(640 / aspect))
        self.size = (max(8, int(height * aspect)), height)
        self.w, self.h = self.size[0] * SCALE, self.size[1] * SCALE
        self.image = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)
        self.rng = random.Random(zlib.crc32(name.encode()))
        self.brush = max(7, min(self.w, self.h) * 0.032)

    def px(self, point):
        margin = self.brush
        return (margin + point[0] * (self.w - 2 * margin), margin + point[1] * (self.h - 2 * margin))

    def wobble(self, points, closed, rough):
        """Resamples a path every few pixels and shakes it like a finger would."""
        path = [self.px(p) for p in points]
        if closed:
            path.append(path[0])
        out = []
        step = self.brush * 1.3
        for (ax, ay), (bx, by) in zip(path, path[1:]):
            count = max(1, int(math.hypot(bx - ax, by - ay) / step))
            for i in range(count):
                t = i / count
                jitter = self.brush * rough
                out.append((ax + (bx - ax) * t + self.rng.uniform(-jitter, jitter),
                            ay + (by - ay) * t + self.rng.uniform(-jitter, jitter)))
        out.append(path[0] if closed else path[-1])
        return out

    def brush_path(self, path, color, width):
        self.draw.line(path, fill=color, width=int(width), joint="curve")
        r = width / 2
        for x, y in (path[0], path[-1]):
            self.draw.ellipse((x - r, y - r, x + r, y + r), fill=color)

    def shape(self, points, fill, edge=None, rough=0.35, width=1.0):
        path = self.wobble(points, True, rough)
        self.draw.polygon(path, fill=fill)
        self.brush_path(path, edge or shade(fill, 0.68), self.brush * width)

    def fur(self, points, fill, edge=None):
        """A shape with a shaggy outline, like the wolverine."""
        path = self.wobble(points, True, 0.9)
        edge = edge or shade(fill, 0.75)
        self.draw.polygon(path, fill=fill)
        self.brush_path(path, edge, self.brush)
        r = self.brush * 0.75
        for x, y in path:
            dx, dy = self.rng.uniform(-r, r) * 0.6, self.rng.uniform(-r, r) * 0.6
            self.draw.ellipse((x + dx - r, y + dy - r, x + dx + r, y + dy + r), fill=edge)
        self.draw.polygon(path, fill=fill)

    def oval(self, x, y, rx, ry, fill, edge=None, furry=False, rough=0.3):
        points = [(x + rx * math.cos(a), y + ry * math.sin(a))
                  for a in (math.tau * i / 14 for i in range(14))]
        if furry:
            self.fur(points, fill, edge)
        else:
            self.shape(points, fill, edge, rough)

    def rect(self, x, y, w, h, fill, edge=None, width=1.0):
        self.shape([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], fill, edge, 0.25, width)

    def stroke(self, points, color, width=0.8):
        self.brush_path(self.wobble(points, False, 0.35), color, self.brush * width)

    def dot(self, x, y, color=BLACK, size=1.0):
        cx, cy = self.px((x, y))
        r = self.brush * size
        self.draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)

    def scribbles(self, x, y, w, h, color, count):
        for _ in range(count):
            sx, sy = x + self.rng.random() * w, y + self.rng.random() * h
            self.stroke([(sx, sy), (sx - 0.02, sy + 0.05), (sx + 0.02, sy + 0.06), (sx, sy + 0.11)], color)

    def windows(self, x, y, w, h, columns, rows, color):
        for i in range(columns):
            for j in range(rows):
                self.rect(x + w * (i + 0.2) / columns, y + h * (j + 0.2) / rows,
                          w * 0.55 / columns, h * 0.5 / rows, color, shade(color, 0.5), 0.5)

    def wheel(self, x, y, rx, ry):
        self.oval(x, y, rx, ry, BLACK, BLACK)
        self.oval(x, y, rx * 0.5, ry * 0.5, DARK, DARK)
        self.dot(x, y, BLACK, 0.5)

    def save(self):
        self.image.resize(self.size, Image.LANCZOS).save(OUT / f"{self.name}.png", optimize=True)


def berry(s):
    s.stroke([(0.5, 0.4), (0.52, 0.12), (0.7, 0.04)], DARK_BROWN, 1.5)
    s.oval(0.72, 0.14, 0.16, 0.09, LEAF)
    for x, y in ((0.3, 0.68), (0.7, 0.68), (0.5, 0.42)):
        s.oval(x, y, 0.27, 0.28, (100, 54, 128))
        s.stroke([(x - 0.14, y - 0.05), (x - 0.08, y - 0.15)], (170, 130, 195))


def mushroom(s):
    s.shape([(0.36, 0.45), (0.64, 0.45), (0.7, 0.98), (0.3, 0.98)], (222, 208, 172))
    s.shape([(0.02, 0.55), (0.14, 0.2), (0.5, 0.03), (0.86, 0.2), (0.98, 0.55), (0.5, 0.62)], RED)
    for x, y in ((0.3, 0.3), (0.6, 0.18), (0.72, 0.42), (0.46, 0.44)):
        s.dot(x, y, WHITE, 1.7)


def fish(s):
    s.shape([(0.68, 0.5), (0.98, 0.1), (0.9, 0.52), (0.98, 0.92)], (176, 100, 60))
    s.shape([(0.02, 0.56), (0.2, 0.24), (0.48, 0.14), (0.74, 0.46), (0.5, 0.86), (0.2, 0.82)], (196, 118, 72))
    s.stroke([(0.3, 0.3), (0.34, 0.56), (0.29, 0.76)], shade((196, 118, 72), 0.6))
    s.scribbles(0.4, 0.35, 0.22, 0.3, shade((196, 118, 72), 0.75), 4)
    s.dot(0.17, 0.45, BLACK, 1.4)


def rabbit(s):
    fill = (164, 150, 132)
    s.oval(0.24, 0.2, 0.08, 0.18, fill, furry=True)
    s.oval(0.45, 0.19, 0.08, 0.18, fill, furry=True)
    s.oval(0.6, 0.7, 0.34, 0.24, fill, furry=True)
    s.oval(0.9, 0.68, 0.08, 0.1, WHITE, furry=True)
    s.oval(0.32, 0.46, 0.24, 0.2, fill, furry=True)
    s.oval(0.34, 0.92, 0.15, 0.06, fill)
    s.oval(0.72, 0.92, 0.2, 0.06, fill)
    s.stroke([(0.24, 0.1), (0.25, 0.28)], (200, 140, 130), 1.2)
    s.dot(0.23, 0.42, BLACK, 1.2)
    s.dot(0.09, 0.5, DARK_BROWN, 1.0)


def beaver(s):
    fill = (122, 78, 34)
    s.shape([(0.7, 0.8), (0.86, 0.66), (0.99, 0.8), (0.88, 0.98), (0.72, 0.94)], (74, 52, 32))
    s.stroke([(0.77, 0.78), (0.93, 0.9)], BLACK, 0.5)
    s.stroke([(0.77, 0.92), (0.92, 0.75)], BLACK, 0.5)
    s.oval(0.52, 0.62, 0.3, 0.33, fill, furry=True)
    s.oval(0.25, 0.4, 0.2, 0.25, fill, furry=True)
    s.oval(0.32, 0.17, 0.05, 0.08, fill)
    s.oval(0.36, 0.93, 0.11, 0.06, DARK_BROWN)
    s.oval(0.62, 0.93, 0.12, 0.06, DARK_BROWN)
    s.rect(0.08, 0.53, 0.07, 0.15, WHITE)
    s.dot(0.18, 0.34)
    s.dot(0.06, 0.43, BLACK, 1.5)
    s.scribbles(0.4, 0.45, 0.3, 0.25, BROWN, 4)


def bush(s):
    for x, y, rx, ry in ((0.24, 0.7, 0.22, 0.27), (0.76, 0.69, 0.22, 0.28), (0.5, 0.47, 0.31, 0.44), (0.5, 0.75, 0.3, 0.22)):
        s.oval(x, y, rx, ry, GREEN, furry=True)
    s.scribbles(0.2, 0.25, 0.6, 0.55, LEAF, 10)
    for x, y in ((0.33, 0.55), (0.66, 0.42), (0.72, 0.72)):
        s.dot(x, y, RED, 1.0)


def animal(s, coat, antlers):
    for x, dark in ((0.36, 0.7), (0.76, 0.7), (0.24, 1.0), (0.64, 1.0)):
        s.shape([(x, 0.6), (x + 0.11, 0.6), (x + 0.08, 0.98), (x, 0.98)], shade(coat, dark))
    s.fur([(0.2, 0.3), (0.36, 0.26), (0.46, 0.46), (0.8, 0.45), (0.95, 0.54), (0.88, 0.74), (0.3, 0.74)], coat)
    s.fur([(0.02, 0.34), (0.16, 0.22), (0.34, 0.26), (0.3, 0.42), (0.05, 0.45)], coat)
    for points in antlers:
        s.stroke(points, TAN, 1.3)
    s.dot(0.18, 0.31)
    s.dot(0.03, 0.39, BLACK, 1.2)
    s.scribbles(0.45, 0.5, 0.35, 0.12, shade(coat, 0.75), 5)


def deer(s):
    animal(s, (156, 100, 44), [[(0.24, 0.23), (0.2, 0.1), (0.08, 0.03)], [(0.2, 0.12), (0.24, 0.02)],
                               [(0.3, 0.23), (0.38, 0.1), (0.5, 0.04)], [(0.37, 0.11), (0.34, 0.01)]])


def moose(s):
    animal(s, (84, 60, 40), [[(0.22, 0.23), (0.1, 0.14), (0.02, 0.02)], [(0.11, 0.14), (0.14, 0.01)],
                             [(0.3, 0.23), (0.46, 0.14), (0.56, 0.01)], [(0.44, 0.14), (0.38, 0.01)],
                             [(0.1, 0.15), (0.46, 0.15)]])


def tree(s):
    s.shape([(0.4, 0.6), (0.6, 0.6), (0.66, 0.99), (0.34, 0.99)], DARK_BROWN)
    for top, bottom, half in ((0.34, 0.82, 0.5), (0.18, 0.6, 0.42), (0.01, 0.4, 0.32)):
        s.fur([(0.5, top), (0.5 + half, bottom), (0.5, bottom - 0.05), (0.5 - half, bottom)], GREEN)
    s.scribbles(0.25, 0.3, 0.5, 0.4, LEAF, 8)


def hydrant(s):
    s.rect(0.2, 0.3, 0.6, 0.66, RED, BLACK)
    s.shape([(0.18, 0.3), (0.3, 0.1), (0.5, 0.02), (0.7, 0.1), (0.82, 0.3)], RED, BLACK)
    s.rect(0.02, 0.46, 0.96, 0.18, shade(RED, 0.75), BLACK)
    s.rect(0.1, 0.88, 0.8, 0.11, shade(RED, 0.75), BLACK)
    s.dot(0.5, 0.55, DARK, 2.0)


def car(s):
    s.shape([(0.02, 0.55), (0.2, 0.46), (0.32, 0.08), (0.68, 0.06), (0.83, 0.44), (0.98, 0.52), (0.98, 0.8), (0.02, 0.8)], BLUE, BLACK)
    s.shape([(0.35, 0.16), (0.49, 0.16), (0.49, 0.44), (0.27, 0.44)], GLASS, BLACK)
    s.shape([(0.54, 0.16), (0.66, 0.16), (0.76, 0.44), (0.54, 0.44)], GLASS, BLACK)
    s.stroke([(0.52, 0.48), (0.52, 0.75)], BLACK, 0.6)
    s.wheel(0.22, 0.8, 0.1, 0.19)
    s.wheel(0.77, 0.8, 0.1, 0.19)
    s.dot(0.05, 0.6, YELLOW, 1.3)


def bus(s):
    s.shape([(0.02, 0.1), (0.1, 0.03), (0.97, 0.05), (0.98, 0.8), (0.02, 0.8)], YELLOW, BLACK)
    s.windows(0.04, 0.1, 0.92, 0.4, 6, 1, GLASS)
    s.stroke([(0.04, 0.6), (0.96, 0.6)], BLACK, 0.6)
    s.wheel(0.2, 0.82, 0.075, 0.17)
    s.wheel(0.8, 0.82, 0.075, 0.17)


def streetlight(s):
    s.rect(0.4, 0.08, 0.14, 0.9, DARK, BLACK)
    s.stroke([(0.47, 0.08), (0.6, 0.03), (0.82, 0.07)], BLACK, 2.0)
    s.shape([(0.62, 0.08), (0.95, 0.08), (0.99, 0.15), (0.6, 0.15)], (240, 208, 90), BLACK)
    s.rect(0.22, 0.94, 0.5, 0.05, DARK, BLACK)


def building_with_roof(s, wall, roof):
    s.rect(0.1, 0.42, 0.8, 0.56, wall)
    s.rect(0.7, 0.08, 0.1, 0.25, BRICK)
    s.shape([(0.01, 0.46), (0.5, 0.02), (0.99, 0.46)], roof, BLACK)
    s.rect(0.43, 0.68, 0.15, 0.3, DARK_BROWN, BLACK)
    s.windows(0.13, 0.5, 0.26, 0.24, 1, 1, GLASS)
    s.windows(0.62, 0.5, 0.26, 0.24, 1, 1, GLASS)
    s.dot(0.55, 0.83, YELLOW, 0.6)


def house(s):
    building_with_roof(s, TAN, (104, 56, 46))


def shop(s):
    building_with_roof(s, RED, DARK)
    for i in range(6):
        s.rect(0.14 + i * 0.12, 0.45, 0.12, 0.07, WHITE if i % 2 else (60, 130, 90))


def apartment(s):
    s.rect(0.03, 0.04, 0.94, 0.95, BRICK, BLACK)
    s.windows(0.06, 0.08, 0.88, 0.76, 3, 6, (224, 205, 120))
    s.rect(0.38, 0.86, 0.24, 0.13, DARK_BROWN, BLACK)


def office(s):
    s.rect(0.04, 0.05, 0.92, 0.94, (112, 124, 136), BLACK)
    s.windows(0.08, 0.07, 0.84, 0.9, 3, 10, GLASS)


def skyscraper(s):
    s.stroke([(0.5, 0.01), (0.5, 0.14)], BLACK, 1.5)
    s.rect(0.26, 0.13, 0.48, 0.16, shade(BLUE, 0.8), BLACK)
    s.rect(0.06, 0.28, 0.88, 0.71, BLUE, BLACK)
    s.windows(0.1, 0.3, 0.8, 0.67, 3, 13, GLASS)


def hill(s):
    s.fur([(0.01, 0.99), (0.16, 0.5), (0.4, 0.22), (0.62, 0.25), (0.85, 0.55), (0.99, 0.99)], LEAF)
    s.scribbles(0.2, 0.4, 0.6, 0.4, GREEN, 9)


def mountain(s):
    rock = (112, 102, 94)
    s.shape([(0.01, 0.99), (0.34, 0.3), (0.5, 0.03), (0.66, 0.34), (0.76, 0.28), (0.99, 0.99)], rock, BLACK)
    s.shape([(0.37, 0.25), (0.5, 0.03), (0.63, 0.29), (0.56, 0.25), (0.5, 0.37), (0.45, 0.26)], WHITE, GREY)
    s.scribbles(0.25, 0.5, 0.5, 0.35, shade(rock, 0.7), 8)


def cloud(s):
    for x, y, rx, ry in ((0.24, 0.66, 0.22, 0.3), (0.76, 0.66, 0.22, 0.3), (0.5, 0.46, 0.27, 0.42), (0.5, 0.72, 0.3, 0.25)):
        s.oval(x, y, rx, ry, WHITE, (204, 214, 226), furry=True)


def island(s):
    s.oval(0.5, 0.86, 0.48, 0.12, (214, 186, 112))
    s.stroke([(0.48, 0.82), (0.53, 0.55), (0.56, 0.28)], DARK_BROWN, 3.0)
    for tip in ((0.26, 0.3), (0.34, 0.06), (0.7, 0.04), (0.86, 0.3), (0.72, 0.46)):
        s.stroke([(0.56, 0.26), ((0.56 + tip[0]) / 2, tip[1] - 0.06), tip], GREEN, 2.6)
    s.dot(0.53, 0.33, DARK_BROWN, 1.6)


def land(s, patches):
    s.shape([(0.03, 0.55), (0.12, 0.25), (0.34, 0.3), (0.48, 0.06), (0.7, 0.2), (0.96, 0.18), (0.9, 0.55),
             (0.98, 0.8), (0.66, 0.96), (0.52, 0.74), (0.3, 0.92), (0.14, 0.78)], (104, 140, 66), DARK_BROWN, 0.8)
    for x, y, color in patches:
        s.oval(x, y, 0.11, 0.1, color, rough=0.9)
    s.scribbles(0.2, 0.3, 0.6, 0.4, GREEN, 7)


def country(s):
    land(s, [(0.3, 0.55, TAN), (0.7, 0.4, LEAF)])
    s.stroke([(0.48, 0.1), (0.46, 0.4), (0.56, 0.55), (0.52, 0.72)], (80, 140, 200), 0.8)


def continent(s):
    land(s, [(0.28, 0.5, TAN), (0.7, 0.66, TAN), (0.7, 0.34, (112, 102, 94)), (0.5, 0.45, GREEN)])


def ocean(s):
    s.oval(0.5, 0.56, 0.49, 0.42, (44, 96, 160), rough=0.7)
    for x, y in ((0.24, 0.4), (0.55, 0.3), (0.42, 0.62), (0.7, 0.56), (0.3, 0.76), (0.6, 0.82)):
        s.stroke([(x - 0.08, y), (x - 0.04, y - 0.04), (x, y), (x + 0.04, y - 0.04), (x + 0.08, y)], (146, 196, 232))


def moon(s):
    s.oval(0.5, 0.5, 0.49, 0.49, (188, 186, 182), DARK)
    for x, y, r in ((0.32, 0.3, 0.12), (0.68, 0.62, 0.16), (0.3, 0.7, 0.08), (0.66, 0.24, 0.07)):
        s.oval(x, y, r, r, (148, 146, 142))


def shell(s):
    s.shape([(0.01, 0.5), (0.3, 0.1), (0.98, 0.12), (0.98, 0.88), (0.3, 0.9)], OLIVE, BLACK)
    s.stroke([(0.7, 0.15), (0.7, 0.85)], BLACK, 1.5)


def bomb(s):
    s.shape([(0.3, 0.28), (0.14, 0.02), (0.86, 0.02), (0.7, 0.28)], DARK, BLACK)
    s.oval(0.5, 0.6, 0.42, 0.38, DARK, BLACK)
    s.stroke([(0.28, 0.5), (0.36, 0.38)], GREY, 1.5)


def bg_tree(s):
    s.shape([(0.44, 0.75), (0.56, 0.75), (0.58, 0.99), (0.42, 0.99)], DARK_BROWN)
    s.fur([(0.5, 0.01), (0.72, 0.34), (0.62, 0.34), (0.86, 0.62), (0.72, 0.62), (0.98, 0.9),
           (0.02, 0.9), (0.28, 0.62), (0.14, 0.62), (0.38, 0.34), (0.28, 0.34)], GREEN)


def bg_building(s):
    s.rect(0.03, 0.03, 0.94, 0.96, (118, 128, 142), (70, 76, 88))
    s.windows(0.08, 0.06, 0.84, 0.9, 3, 7, (170, 190, 204))


def tuft(s):
    for x, lean in ((0.2, -0.12), (0.4, -0.04), (0.6, 0.06), (0.8, 0.14)):
        s.stroke([(0.5 + (x - 0.5) * 0.5, 0.98), (x + lean, 0.1)], GREEN, 2.0)


def trap(s):
    s.oval(0.5, 0.86, 0.48, 0.13, DARK, BLACK)
    for x in (0.08, 0.22, 0.36, 0.64, 0.78, 0.92):
        s.shape([(x - 0.07, 0.82), (x, 0.08 + abs(x - 0.5) * 0.6), (x + 0.07, 0.82)], GREY, BLACK)
    s.oval(0.5, 0.8, 0.13, 0.11, RED, BLACK)


def wasps(s):
    for x, y in ((0.22, 0.3), (0.72, 0.18), (0.5, 0.56), (0.18, 0.78), (0.8, 0.7)):
        s.oval(x + 0.02, y - 0.12, 0.08, 0.09, WHITE, GREY)
        s.oval(x, y, 0.15, 0.11, YELLOW, BLACK)
        s.stroke([(x, y - 0.1), (x, y + 0.1)], BLACK, 1.0)
        s.dot(x - 0.12, y - 0.01, BLACK, 1.3)


def police(s):
    s.shape([(0.02, 0.56), (0.2, 0.48), (0.32, 0.18), (0.68, 0.17), (0.83, 0.46), (0.98, 0.52), (0.98, 0.8), (0.02, 0.8)], WHITE, BLACK)
    s.rect(0.02, 0.56, 0.96, 0.14, DARK, BLACK)
    s.shape([(0.35, 0.24), (0.49, 0.24), (0.49, 0.46), (0.27, 0.46)], GLASS, BLACK)
    s.shape([(0.54, 0.24), (0.66, 0.24), (0.76, 0.46), (0.54, 0.46)], GLASS, BLACK)
    s.rect(0.4, 0.04, 0.1, 0.11, RED, BLACK)
    s.rect(0.52, 0.04, 0.1, 0.11, BLUE, BLACK)
    s.wheel(0.22, 0.8, 0.1, 0.19)
    s.wheel(0.77, 0.8, 0.1, 0.19)


def helicopter(s):
    s.stroke([(0.04, 0.1), (0.72, 0.1)], BLACK, 1.3)
    s.stroke([(0.38, 0.12), (0.38, 0.32)], BLACK, 1.6)
    s.shape([(0.55, 0.45), (0.92, 0.42), (0.98, 0.2), (0.99, 0.56), (0.55, 0.66)], OLIVE, BLACK)
    s.oval(0.36, 0.56, 0.32, 0.27, OLIVE, BLACK)
    s.shape([(0.08, 0.5), (0.18, 0.36), (0.32, 0.34), (0.3, 0.56)], BLACK, BLACK)
    s.stroke([(0.26, 0.82), (0.24, 0.95)], BLACK)
    s.stroke([(0.5, 0.82), (0.52, 0.95)], BLACK)
    s.stroke([(0.08, 0.9), (0.14, 0.97), (0.66, 0.96)], BLACK, 1.2)


def missile(s):
    s.shape([(0.76, 0.36), (0.9, 0.04), (0.93, 0.36)], RED, BLACK)
    s.shape([(0.76, 0.64), (0.9, 0.96), (0.93, 0.64)], RED, BLACK)
    s.shape([(0.01, 0.5), (0.18, 0.32), (0.92, 0.32), (0.92, 0.68), (0.18, 0.68)], GREY, BLACK)
    s.shape([(0.01, 0.5), (0.18, 0.32), (0.18, 0.68)], RED, BLACK)
    s.shape([(0.92, 0.38), (0.99, 0.5), (0.92, 0.62)], YELLOW, (200, 100, 40))


def meteor(s):
    s.fur([(0.3, 0.4), (0.98, 0.02), (0.8, 0.34), (0.99, 0.36), (0.6, 0.72)], (222, 112, 40), (236, 176, 50))
    s.oval(0.36, 0.64, 0.34, 0.34, (100, 74, 56), BLACK, rough=0.8)
    for x, y in ((0.26, 0.54), (0.46, 0.7), (0.28, 0.8)):
        s.oval(x, y, 0.07, 0.07, (70, 50, 40))


def ufo(s):
    s.oval(0.5, 0.36, 0.22, 0.34, GLASS, BLACK)
    s.oval(0.5, 0.35, 0.09, 0.14, LEAF, BLACK)
    s.dot(0.47, 0.33, BLACK, 0.9)
    s.dot(0.53, 0.33, BLACK, 0.9)
    s.oval(0.5, 0.64, 0.49, 0.24, GREY, BLACK)
    for x in (0.18, 0.34, 0.5, 0.66, 0.82):
        s.dot(x, 0.66, YELLOW, 1.4)
    s.stroke([(0.34, 0.88), (0.28, 0.98)], BLACK)
    s.stroke([(0.66, 0.88), (0.72, 0.98)], BLACK)


# name: aspect (width / height), matching scripts/kinds.gd
SPRITES = {
    berry: 1.0, mushroom: 1.0, fish: 1.8, rabbit: 1.1, beaver: 1.4, bush: 1.4, deer: 1.0, moose: 1.1, tree: 0.6,
    hydrant: 0.7, car: 2.2, bus: 2.6, streetlight: 0.3, house: 1.2, shop: 1.3, apartment: 0.7, office: 0.45,
    skyscraper: 0.25, hill: 2.2, mountain: 1.5, cloud: 2.0, island: 2.5, country: 1.4, ocean: 2.0,
    continent: 1.4, moon: 1.0, shell: 2.0, bomb: 1.0, bg_tree: 0.6, bg_building: 0.45, tuft: 1.6,
    trap: 1.8, wasps: 1.3, police: 2.1, helicopter: 2.0, missile: 3.0, meteor: 1.0, ufo: 2.2,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for paint, aspect in SPRITES.items():
        sketch = Sketch(paint.__name__, aspect)
        sketch.name = paint.__name__
        paint(sketch)
        sketch.save()


if __name__ == "__main__":
    main()
