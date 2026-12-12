#!/usr/bin/env python3
"""Make the Life 2D pixel art set. Every PNG comes from one 24-colour palette.
Run: python3 tools/make_art.py
"""
import os
import math
import random
from PIL import Image

PAL = [
    ("ink", "1d1a26"), ("dark", "332c3d"), ("brown_dark", "4a3428"),
    ("brown", "6b4a36"), ("wood", "8a6647"), ("tan", "b08a5f"),
    ("cream", "f2e4c4"), ("skin_light", "f2d3ac"), ("skin", "d9a878"),
    ("skin_dark", "a87652"), ("hair_dark", "3a2c28"), ("hair_brown", "6b4a32"),
    ("hair_grey", "b8b4ac"), ("grass_dark", "4f7a45"), ("grass", "6f9e55"),
    ("grass_light", "97bd68"), ("water_dark", "2f6584"), ("water", "4d95b8"),
    ("water_light", "8cc9dd"), ("stone_dark", "7d7c74"), ("stone", "a8a69a"),
    ("gold", "d9a44c"), ("red", "c85448"), ("blue", "4e6fa8"),
]
C = {name: i for i, (name, _) in enumerate(PAL)}
RGB = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for _, h in PAL]
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")


def img(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def px(im, x, y, c, a=255):
    if 0 <= x < im.width and 0 <= y < im.height:
        col = RGB[c] if isinstance(c, int) else c
        im.putpixel((x, y), (col[0], col[1], col[2], a))


def box(im, x, y, w, h, c):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            px(im, xx, yy, c)


def rect(im, x, y, w, h, c, a=255):
    col = RGB[c] if isinstance(c, int) else c
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if 0 <= xx < im.width and 0 <= yy < im.height:
                im.putpixel((xx, yy), (col[0], col[1], col[2], a))


def line(im, x0, y0, x1, y1, c):
    dx, dy = abs(x1 - x0), abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx - dy
    while True:
        px(im, x0, y0, c)
        if x0 == x1 and y0 == y1:
            break
        e2 = 2 * err
        if e2 > -dy:
            err -= dy
            x0 += sx
        if e2 < dx:
            err += dx
            y0 += sy


def dither(im, x, y, w, h, c, seed, chance=0.18):
    rnd = random.Random(seed)
    for yy in range(y, y + h):
        for xx in range(x, y * 0 + x + w):
            if rnd.random() < chance and (xx + yy) % 2 == 0:
                px(im, xx, yy, c)


def save(im, rel):
    path = os.path.join(ASSETS, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


# ---------------------------------------------------------------- 32 px tiles

def t_grass(seed):
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["grass"])
    rnd = random.Random(seed)
    for _ in range(20):
        x, y = rnd.randrange(32), rnd.randrange(32)
        px(im, x, y, C["grass_dark"])
        px(im, x, y - 1, C["grass_light"])
    for _ in range(7):
        x, y = rnd.randrange(2, 30), rnd.randrange(3, 30)
        px(im, x, y, C["grass_dark"])
        px(im, x + 1, y - 1, C["grass_light"])
    if seed % 2:
        for x in range(0, 32, 8):
            px(im, x + 2, 6, C["grass_light"])
    return im


def t_noise(base, dark, light, seed, specks=34):
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, base)
    rnd = random.Random(seed)
    for _ in range(specks):
        x, y = rnd.randrange(32), rnd.randrange(32)
        px(im, x, y, dark if rnd.random() < 0.7 else light)
    return im


def t_water(frame):
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["water"])
    for y in range(2, 32, 7):
        off = frame * 3
        for x in range(0, 32, 6):
            line(im, (x + off) % 32, y, (x + off + 3) % 32, y, C["water_light"])
            px(im, (x + off + 1) % 32, y + 1, C["water_dark"])
    dither(im, 0, 0, 32, 32, C["water_dark"], 3 + frame, 0.08)
    return im


def t_road(seed=1):
    return t_noise(C["dark"], C["ink"], C["stone_dark"], seed, 42)


def t_lane():
    im = t_road(9)
    for x in range(2, 32, 10):
        rect(im, x, 15, 6, 2, C["gold"])
    return im


def t_crossing():
    im = t_road(10)
    for x in range(1, 32, 7):
        rect(im, x, 2, 4, 28, C["cream"])
    return im


def t_pave(seed):
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["stone"])
    rnd = random.Random(seed)
    for _ in range(16):
        px(im, rnd.randrange(32), rnd.randrange(32), C["stone_dark"])
    for y in range(0, 32, 16):
        rect(im, 0, y, 32, 1, C["stone_dark"])
        off = 8 if (y // 16) % 2 else 0
        for x in range(off, 32, 16):
            rect(im, x, y, 1, 16, C["stone_dark"])
    return im


def t_kerb():
    im = t_pave(4)
    rect(im, 0, 0, 32, 5, C["stone_dark"])
    rect(im, 0, 5, 32, 2, C["stone"])
    return im


def t_wall():
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["red"])
    for y in range(0, 32, 8):
        rect(im, 0, y, 32, 1, C["brown_dark"])
        off = 0 if (y // 8) % 2 == 0 else 8
        for x in range(off, 32, 16):
            rect(im, x, y, 1, 8, C["brown_dark"])
            px(im, x + 1, y + 1, C["gold"])
    return im


def t_fence():
    im = img(32, 32)
    rect(im, 0, 10, 32, 3, C["wood"])
    rect(im, 0, 21, 32, 3, C["wood"])
    for x in range(2, 32, 10):
        rect(im, x, 6, 3, 24, C["brown"])
        px(im, x, 6, C["tan"])
    return im


def t_hedge():
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["grass_dark"])
    rnd = random.Random(6)
    for _ in range(40):
        x, y = rnd.randrange(32), rnd.randrange(32)
        px(im, x, y, C["grass"])
        if rnd.random() < 0.4:
            px(im, x + 1, y, C["grass_light"])
    return im


def t_roof():
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["red"])
    for y in range(0, 32, 8):
        rect(im, 0, y, 32, 1, C["brown_dark"])
        for x in range((y // 8 % 2) * 4, 32, 8):
            rect(im, x, y + 1, 7, 6, C["brown"])
            px(im, x, y + 1, C["gold"])
    return im


def t_brick():
    im = t_wall()
    dither(im, 0, 0, 32, 32, C["brown"], 21, 0.08)
    return im


def t_glass():
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["water_dark"])
    rect(im, 2, 2, 28, 28, C["water_light"])
    for i in range(0, 24, 4):
        line(im, 4 + i, 28, 20 + i, 6, C["cream"])
    rect(im, 15, 0, 2, 32, C["stone_dark"])
    return im


def t_shopfront():
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["wood"])
    for x in range(0, 32, 8):
        rect(im, x, 0, 4, 9, C["red"] if (x // 8) % 2 == 0 else C["cream"])
    rect(im, 0, 9, 32, 2, C["brown_dark"])
    rect(im, 2, 12, 28, 17, C["water_light"])
    rect(im, 4, 14, 10, 13, C["water"])
    rect(im, 20, 14, 8, 13, C["water"])
    return im


def t_door(open_door):
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["brick"] if False else C["brown"])
    rect(im, 5, 4, 22, 28, C["brown_dark"])
    if open_door:
        rect(im, 7, 6, 9, 26, C["ink"])
        rect(im, 16, 6, 9, 26, C["wood"])
        px(im, 23, 19, C["gold"])
    else:
        rect(im, 7, 6, 18, 26, C["wood"])
        rect(im, 9, 8, 14, 10, C["tan"])
        px(im, 22, 19, C["gold"])
    return im


def t_window(lit):
    im = img(32, 32)
    rect(im, 0, 0, 32, 32, C["brown_dark"])
    rect(im, 4, 4, 24, 24, C["gold"] if lit else C["water_dark"])
    if lit:
        rect(im, 6, 6, 20, 20, C["gold"])
        rect(im, 6, 6, 8, 20, C["cream"], 160)
    else:
        rect(im, 6, 6, 20, 20, C["water"])
        line(im, 8, 24, 16, 8, C["water_light"])
    rect(im, 15, 4, 2, 24, C["brown_dark"])
    return im


def t_shadow():
    im = img(32, 32)
    for r in range(13, 0, -1):
        a = int(36 * (1 - r / 14.0))
        for x in range(16 - r, 16 + r):
            if 0 <= x < 32:
                im.putpixel((x, 22), (0, 0, 0, a))
    return im


TILE_ORDER = ["grass1", "grass2", "grass3", "dirt", "sand", "water1", "water2",
    "road", "lane", "crossing", "pave1", "pave2", "pave3", "kerb", "wall", "fence",
    "hedge", "roof", "brick", "glass", "shopfront", "door_closed", "door_open",
    "window_lit", "window_dark", "shadow"]


def make_tileset():
    atlas = img(13 * 32, 2 * 32)
    tiles = [
        t_grass(1), t_grass(2), t_grass(3),
        t_noise(C["brown"], C["brown_dark"], C["tan"], 4),
        t_noise(C["tan"], C["wood"], C["cream"], 5),
        t_water(0), t_water(1), t_road(7), t_lane(), t_crossing(),
        t_pave(1), t_pave(2), t_pave(3), t_kerb(), t_wall(), t_fence(),
        t_hedge(), t_roof(), t_brick(), t_glass(), t_shopfront(),
        t_door(False), t_door(True), t_window(True), t_window(False), t_shadow(),
    ]
    for i, tile in enumerate(tiles):
        atlas.paste(tile, ((i % 13) * 32, (i // 13) * 32))
    save(atlas, "tileset.png")
    return atlas


# ---------------------------------------------------------------- building fronts

def building(style):
    im = img(128, 96)
    rnd = random.Random(style)
    base = {"house": C["cream"], "flat": C["stone"], "shop": C["tan"],
        "office": C["blue"], "factory": C["stone_dark"], "mall": C["cream"],
        "church": C["stone"], "station": C["stone"]}[style]
    roof = {"house": C["red"], "flat": C["dark"], "shop": C["red"],
        "office": C["dark"], "factory": C["brown_dark"], "mall": C["brown"],
        "church": C["blue"], "station": C["dark"]}[style]
    rect(im, 0, 18, 128, 78, base)
    dither(im, 0, 18, 128, 78, C["stone_dark"] if base == C["cream"] else C["dark"], style.__hash__(), 0.05)
    # Roof band or shape.
    if style in ("house", "church"):
        for i in range(28):
            line(im, 4 + i * 2, 22 - i // 2, 124 - i * 2, 22 - i // 2, roof)
        rect(im, 0, 20, 128, 4, roof)
        if style == "church":
            rect(im, 60, 0, 8, 22, roof)
            rect(im, 56, 6, 16, 4, roof)
    elif style == "factory":
        for x in range(0, 128, 24):
            for i in range(12):
                line(im, x + i, 22, x + i, 8, roof)
            rect(im, x, 8, 24, 2, roof)
        rect(im, 100, 0, 12, 24, C["brown"])
    elif style == "station":
        rect(im, 0, 12, 128, 10, roof)
        for x in range(8, 128, 16):
            rect(im, x, 12, 3, 10, C["stone_dark"])
    else:
        rect(im, 0, 10, 128, 12, roof)
        for x in range(0, 128, 12):
            px(im, x, 11, C["red"] if style == "shop" else C["stone_dark"])
    # Facade details.
    if style == "shop":
        for x in range(0, 128, 16):
            rect(im, x, 32, 8, 8, C["red"] if (x // 16) % 2 == 0 else C["cream"])
        rect(im, 0, 40, 128, 3, C["brown_dark"])
    if style == "office" or style == "mall":
        for x in range(12, 120, 20):
            for y in range(30, 88, 18):
                rect(im, x, y, 16, 12, C["water"])
                rect(im, x + 1, y + 1, 14, 4, C["water_light"])
                rect(im, x + 1, y + 7, 14, 4, C["water_dark"])
    elif style == "church":
        for x in (24, 88):
            rect(im, x, 36, 14, 28, C["blue"])
            rect(im, x + 2, 38, 10, 24, C["water"])
            rect(im, x + 5, 38, 4, 24, C["stone_dark"])
    else:
        for x in range(14, 114, 26):
            for y in (30, 52):
                rect(im, x, y, 16, 16, C["brown_dark"])
                rect(im, x + 2, y + 2, 12, 12, C["gold"] if (x + y) % 4 else C["water"])
                rect(im, x + 7, y + 2, 2, 12, C["brown_dark"])
    # Door.
    dx = 54 if style != "mall" else 56
    rect(im, dx, 68, 22, 28, C["brown_dark"])
    rect(im, dx + 2, 70, 18, 26, C["wood"])
    if style == "mall":
        rect(im, dx + 2, 70, 18, 12, C["water_light"])
    px(im, dx + 16, 84, C["gold"])
    # Sign board, filled with a name on top of it.
    rect(im, 8, 22, 112, 9, C["brown_dark"])
    rect(im, 10, 23, 108, 6, C["gold"])
    save(im, "buildings/%s.png" % style)


def make_buildings():
    for style in ("house", "flat", "shop", "office", "factory", "mall", "church", "station"):
        building(style)
    sign = img(112, 16)
    rect(sign, 0, 0, 112, 16, C["brown_dark"])
    rect(sign, 1, 1, 110, 14, C["gold"])
    rect(sign, 3, 3, 106, 1, C["cream"])
    rect(sign, 3, 13, 106, 1, C["brown"])
    save(sign, "buildings/sign_board.png")
    sign2 = img(64, 16)
    rect(sign2, 0, 0, 64, 16, C["brown_dark"])
    rect(sign2, 1, 1, 62, 14, C["dark"])
    rect(sign2, 3, 3, 58, 1, C["gold"])
    save(sign2, "ui/sign_dark.png")


# ---------------------------------------------------------------- people

VARIANTS = [
    # skin, hair, shirt, pants, style
    ("skin", "hair_brown", "blue", "dark", "tee"),
    ("skin_light", "gold", "red", "brown_dark", "tee"),
    ("skin_dark", "hair_dark", "grass", "dark", "broad"),
    ("skin", "hair_dark", "cream", "blue", "dress"),
    ("skin_light", "hair_brown", "gold", "brown_dark", "coat"),
    ("skin_dark", "hair_grey", "brown", "dark", "elder"),
    ("skin", "hair_grey", "blue", "stone_dark", "elder"),
    ("skin_light", "hair_grey", "cream", "brown", "elder"),
    ("skin_light", "hair_brown", "red", "blue", "child"),
    ("skin", "hair_dark", "gold", "dark", "child"),
    ("skin_dark", "hair_dark", "grass", "brown_dark", "child"),
    ("skin", "hair_dark", "blue", "dark", "worker"),
    ("skin_light", "hair_brown", "grass", "blue", "worker"),
    ("skin_dark", "hair_brown", "cream", "dark", "broad"),
]


def person_frame(skin, hair, shirt, pants, style, direction, step, pose="walk"):
    s, h, sh, pa = C[skin], C[hair], C[shirt], C[pants]
    im = img(16, 24)
    if style == "child":
        top, bottom = 7, 23
    elif style == "elder":
        top, bottom = 5, 23
    else:
        top, bottom = 3, 23
    if pose == "sleep":
        rect(im, 1, 14, 14, 8, C["ink"])
        rect(im, 2, 15, 12, 6, sh)
        rect(im, 9, 12, 6, 6, C["ink"])
        rect(im, 10, 13, 4, 4, s)
        rect(im, 10, 12, 4, 2, h)
        px(im, 12, 15, C["ink"])
        rect(im, 1, 20, 3, 2, pa)
        return im
    if pose == "sit":
        rect(im, 3, 12, 10, 7, C["ink"])
        rect(im, 4, 13, 8, 5, sh)
        rect(im, 4, 18, 8, 3, C["ink"])
        rect(im, 4, 18, 7, 2, pa)
        rect(im, 5, 8, 6, 6, C["ink"])
        rect(im, 6, 9, 5, 4, s)
        rect(im, 6, 8, 5, 2, h)
        px(im, 8, 11, C["ink"])
        return im
    legs = [(0, 0), (1, -1), (0, 0), (-1, 1)] if pose == "walk" else [(0, 0), (0, 0), (0, 0), (0, 0)]
    off1, lift1 = legs[step % 4][0], legs[step % 4][1]
    off2, lift2 = legs[(step + 2) % 4][0], legs[(step + 2) % 4][1]
    leg_top = bottom - 6
    # Legs with outline and shoes.
    for lx, off, lift in ((5, off1, lift1), (9, off2, lift2)):
        rect(im, lx + off - 1, leg_top, 3, 6 - lift, C["ink"])
        rect(im, lx + off, leg_top + 1, 2, 5 - lift, pa)
        rect(im, lx + off - 1, bottom - lift - 1, 4, 2, C["ink"])
        rect(im, lx + off, bottom - lift - 1, 3, 1, C["brown_dark"])
    # Body. A small bounce makes the walk easy to read.
    bob = -1 if pose == "walk" and step % 2 == 1 else 0
    body_y = top + 7 + bob
    body_w = 11 if style in ("broad", "coat") else 9
    bx = (16 - body_w) // 2
    rect(im, bx - 1, body_y - 1, body_w + 2, 9, C["ink"])
    rect(im, bx, body_y, body_w, 7, sh)
    rect(im, bx + body_w - 2, body_y, 2, 7, C["dark"])
    rect(im, bx, body_y + 7, body_w, 1, C["brown_dark"])
    if style == "dress":
        for i in range(5):
            rect(im, bx - i, body_y + 5 + i, body_w + 2 * i, 1, sh)
    # Arms swing with the legs.
    arm_swing = 1 if step % 2 == 0 else -1
    if pose == "work":
        rect(im, 0, body_y + 2, 4, 3, C["ink"])
        rect(im, 12, body_y + 2, 4, 3, C["ink"])
        rect(im, 1, body_y + 2, 3, 2, sh)
        rect(im, 12, body_y + 2, 3, 2, sh)
        rect(im, 12, body_y + 1, 3, 2, C["gold"])
    else:
        rect(im, bx - 3, body_y + 1 + arm_swing, 3, 6, C["ink"])
        rect(im, bx - 2, body_y + 2 + arm_swing, 2, 4, s)
        rect(im, bx + body_w, body_y + 1 - arm_swing, 3, 6, C["ink"])
        rect(im, bx + body_w, body_y + 2 - arm_swing, 2, 4, s)
    # Head.
    hy = top + bob
    rect(im, 4, hy - 1, 9, 9, C["ink"])
    rect(im, 5, hy, 7, 7, s)
    rect(im, 5, hy + 5, 7, 2, s)
    if direction == 3:
        rect(im, 4, hy - 1, 9, 5, h)
        rect(im, 4, hy, 2, 5, h)
        px(im, 11, hy + 4, C["ink"])
    elif direction == 2:
        rect(im, 4, hy - 1, 9, 6, h)
        rect(im, 4, hy - 1, 2, 7, h)
        px(im, 6, hy + 4, C["ink"])
    elif direction == 1:
        rect(im, 4, hy - 1, 9, 7, h)
    else:
        rect(im, 4, hy - 1, 9, 3, h)
        rect(im, 4, hy, 2, 5, h)
        rect(im, 11, hy, 2, 5, h)
        px(im, 7, hy + 4, C["ink"])
        px(im, 10, hy + 4, C["ink"])
        px(im, 8, hy + 6, C["skin_dark"])
    if style == "elder":
        rect(im, 12, body_y + 5, 2, 12, C["wood"])
    if style == "worker":
        rect(im, bx - 1, body_y - 1, body_w + 2, 2, C["gold"])
    return im


def make_people():
    for index, (skin, hair, shirt, pants, style) in enumerate(VARIANTS):
        sheet = img(64, 120)
        for direction in range(4):
            for step in range(4):
                sheet.paste(person_frame(skin, hair, shirt, pants, style, direction, step), (step * 16, direction * 24))
        for col, pose in enumerate(("idle", "sit", "work", "sleep")):
            sheet.paste(person_frame(skin, hair, shirt, pants, style, 0, 0, pose), (col * 16, 96))
        save(sheet, "people/person_%02d.png" % (index + 1))


# ---------------------------------------------------------------- props

def prop_tree(big):
    im = img(32, 48 if big else 40)
    base = 44 if big else 36
    rect(im, 14, base - 14, 5, 14, C["brown_dark"])
    rect(im, 15, base - 13, 3, 12, C["wood"])
    r = 15 if big else 11
    cy = 15 if big else 14
    for yy in range(-r - 1, r + 2):
        for xx in range(-r - 1, r + 2):
            d = xx * xx + yy * yy
            if r * r < d <= (r + 1) * (r + 1):
                px(im, 16 + xx, cy + yy, C["ink"])
    for yy in range(-r, r + 1):
        for xx in range(-r, r + 1):
            if xx * xx + yy * yy <= r * r:
                px(im, 16 + xx, cy + yy, C["grass_dark"] if yy > 2 else C["grass"])
    for yy in range(-r + 2, 2):
        for xx in range(-r + 2, 2):
            if xx * xx + yy * yy <= (r - 3) * (r - 3):
                px(im, 16 + xx, cy + yy, C["grass_light"] if (xx + yy) % 3 else C["grass"])
    return im


def make_props():
    bench = img(32, 32)
    rect(bench, 3, 15, 26, 4, C["wood"])
    rect(bench, 3, 10, 26, 4, C["wood"])
    rect(bench, 4, 19, 3, 11, C["brown_dark"])
    rect(bench, 25, 19, 3, 11, C["brown_dark"])
    rect(bench, 3, 14, 26, 1, C["gold"])
    save(bench, "props/bench.png")
    bin_im = img(32, 32)
    rect(bin_im, 9, 13, 14, 17, C["ink"])
    rect(bin_im, 10, 14, 12, 14, C["stone_dark"])
    rect(bin_im, 8, 10, 16, 4, C["dark"])
    rect(bin_im, 11, 18, 2, 8, C["stone"])
    save(bin_im, "props/bin.png")
    lamp = img(32, 48)
    rect(lamp, 14, 12, 4, 34, C["dark"])
    rect(lamp, 10, 8, 12, 6, C["ink"])
    rect(lamp, 11, 9, 10, 3, C["gold"])
    rect(lamp, 12, 44, 8, 3, C["stone_dark"])
    save(lamp, "props/lamp.png")
    save(prop_tree(False), "props/tree_small.png")
    save(prop_tree(True), "props/tree_large.png")
    bush = img(32, 32)
    for yy in range(16, 30):
        for xx in range(4, 29):
            if (xx - 16) ** 2 / 90 + (yy - 24) ** 2 / 30 <= 1:
                px(bush, xx, yy, C["grass_dark"] if yy > 24 else C["grass"])
    save(bush, "props/bush.png")
    flowers = img(32, 32)
    rect(flowers, 3, 22, 26, 7, C["brown_dark"])
    for x in range(6, 28, 5):
        px(flowers, x, 20, C["grass"])
        px(flowers, x, 18, C["gold"] if x % 3 else C["red"])
        px(flowers, x + 1, 18, C["cream"])
    save(flowers, "props/flowerbed.png")
    puddle = img(32, 32)
    for yy in range(16, 29):
        for xx in range(2, 30):
            if (xx - 16) ** 2 / 150 + (yy - 22) ** 2 / 24 <= 1:
                px(puddle, xx, yy, C["water"])
                if yy < 21:
                    px(puddle, xx, yy, C["water_light"])
    save(puddle, "props/puddle.png")
    litter = img(16, 16)
    rect(litter, 3, 8, 6, 4, C["cream"])
    rect(litter, 8, 5, 4, 5, C["stone"])
    px(litter, 10, 7, C["red"])
    save(litter, "props/litter.png")
    boxes = img(32, 32)
    rect(boxes, 4, 12, 15, 15, C["wood"])
    rect(boxes, 6, 14, 11, 11, C["tan"])
    rect(boxes, 11, 14, 2, 11, C["brown_dark"])
    rect(boxes, 16, 20, 12, 10, C["tan"])
    rect(boxes, 16, 20, 12, 2, C["cream"])
    save(boxes, "props/boxes.png")
    crate = img(32, 32)
    rect(crate, 5, 9, 22, 22, C["brown_dark"])
    rect(crate, 7, 11, 18, 18, C["wood"])
    line(crate, 7, 11, 25, 29, C["tan"])
    line(crate, 25, 11, 7, 29, C["tan"])
    save(crate, "props/crate.png")
    ball = img(16, 16)
    for yy in range(2, 14):
        for xx in range(2, 14):
            if (xx - 8) ** 2 + (yy - 8) ** 2 <= 36:
                px(ball, xx, yy, C["red"] if yy < 8 else C["cream"])
    save(ball, "props/ball.png")
    bike = img(32, 32)
    for cx in (7, 25):
        for yy in range(-6, 7):
            for xx in range(-6, 7):
                if 20 <= xx * xx + yy * yy <= 42:
                    px(bike, cx + xx, 22 + yy, C["ink"])
    line(bike, 7, 22, 16, 12, C["red"])
    line(bike, 16, 12, 25, 22, C["red"])
    line(bike, 7, 22, 25, 22, C["red"])
    line(bike, 14, 9, 18, 9, C["dark"])
    save(bike, "props/bike.png")
    cat = img(24, 20)
    rect(cat, 4, 8, 12, 7, C["tan"])
    rect(cat, 15, 4, 7, 7, C["tan"])
    line(cat, 16, 4, 16, 1, C["tan"])
    line(cat, 20, 4, 20, 1, C["tan"])
    px(cat, 18, 6, C["ink"])
    px(cat, 21, 6, C["ink"])
    line(cat, 4, 10, 1, 6, C["tan"])
    save(cat, "props/cat.png")
    bird = img(16, 12)
    rect(bird, 4, 5, 7, 4, C["blue"])
    rect(bird, 10, 3, 4, 4, C["blue"])
    px(bird, 13, 4, C["gold"])
    px(bird, 11, 4, C["ink"])
    line(bird, 5, 5, 2, 2, C["water_dark"])
    save(bird, "props/bird.png")
    flag = img(16, 16)
    rect(flag, 2, 0, 2, 16, C["dark"])
    for x in range(4, 15):
        for y in range(2, 9):
            if x < 14 - abs(y - 5):
                px(flag, x, y, C["red"] if y < 6 else C["gold"])
    save(flag, "props/flag.png")


def make_vehicles():
    colors = ["red", "blue", "grass", "gold", "cream", "stone_dark"]
    kinds = [("sedan", 30, 16), ("hatch", 28, 16), ("pickup", 32, 18), ("sport", 30, 14)]
    for kind, w, h in kinds:
        for ci, color in enumerate(colors):
            im = img(32, 20)
            body = C[color]
            rect(im, 2, 8, w - 4, 7, C["ink"])
            rect(im, 3, 8, w - 6, 6, body)
            rect(im, 3, 13, w - 6, 1, C["dark"])
            cab_w = 12 if kind != "pickup" else 9
            cab_x = 8 if kind != "pickup" else 6
            rect(im, cab_x, 4, cab_w, 6, C["ink"])
            rect(im, cab_x + 1, 5, cab_w - 2, 4, C["water_light"])
            rect(im, cab_x + 2, 6, cab_w - 4, 2, C["water"])
            if kind == "pickup":
                rect(im, 15, 7, 10, 5, C["ink"])
                rect(im, 16, 7, 8, 4, body)
            for wx in (7, w - 7):
                rect(im, wx, 13, 4, 4, C["ink"])
                rect(im, wx + 1, 14, 2, 2, C["stone_dark"])
            px(im, w - 4, 9, C["gold"])
            px(im, 4, 9, C["red"])
            save(im, "cars/%s_%d.png" % (kind, ci + 1))
    van = img(40, 22)
    rect(van, 2, 6, 36, 11, C["ink"])
    rect(van, 3, 7, 34, 9, C["cream"])
    rect(van, 26, 9, 9, 5, C["water"])
    rect(van, 6, 9, 10, 6, C["tan"])
    for wx in (8, 32):
        rect(van, wx, 16, 4, 4, C["ink"])
    save(van, "cars/van.png")
    bus = img(64, 24)
    rect(bus, 1, 4, 62, 16, C["ink"])
    rect(bus, 2, 5, 60, 14, C["red"])
    rect(bus, 4, 7, 54, 6, C["cream"])
    for x in range(5, 56, 9):
        rect(bus, x, 8, 7, 5, C["water_light"])
    rect(bus, 58, 7, 3, 6, C["water"])
    for wx in (10, 26, 46, 56):
        rect(bus, wx, 18, 5, 4, C["dark"])
    save(bus, "cars/bus.png")


# ---------------------------------------------------------------- UI

def make_ui():
    panel = img(32, 32)
    rect(panel, 0, 0, 32, 32, C["dark"])
    rect(panel, 1, 1, 30, 30, C["brown_dark"])
    rect(panel, 2, 2, 28, 28, C["dark"])
    for i in range(3):
        rect(panel, 2 + i, 2 + i, 28 - i * 2, 1, C["gold"] if i == 0 else C["brown"])
        rect(panel, 2 + i, 29 - i, 28 - i * 2, 1, C["ink"])
    save(panel, "ui/panel.png")
    for state, top, bottom in (("normal", C["brown"], C["brown_dark"]), ("hover", C["gold"], C["brown"]), ("pressed", C["brown_dark"], C["ink"])):
        button = img(48, 20)
        rect(button, 0, 0, 48, 20, C["ink"])
        rect(button, 1, 1, 46, 18, bottom)
        rect(button, 1, 1, 46, 9, top)
        rect(button, 2, 2, 44, 1, C["cream"] if state == "hover" else C["tan"])
        save(button, "ui/button_%s.png" % state)
    icons = {}
    coins = img(16, 16)
    for y in range(3, 13):
        for x in range(3, 13):
            if (x - 8) ** 2 + (y - 8) ** 2 <= 25:
                px(coins, x, y, C["gold"])
    rect(coins, 7, 5, 2, 6, C["brown"])
    rect(coins, 6, 6, 4, 1, C["brown"])
    rect(coins, 6, 9, 4, 1, C["brown"])
    icons["money"] = coins
    cross = img(16, 16)
    rect(cross, 6, 2, 4, 12, C["red"])
    rect(cross, 2, 6, 12, 4, C["red"])
    rect(cross, 7, 2, 2, 12, C["cream"])
    icons["health"] = cross
    smile = img(16, 16)
    rect(smile, 2, 2, 12, 12, C["gold"])
    rect(smile, 4, 4, 8, 8, C["cream"])
    px(smile, 6, 7, C["ink"]); px(smile, 9, 7, C["ink"])
    for x in range(5, 11):
        px(smile, x, 10 if x < 9 else 9, C["ink"])
    icons["mood"] = smile
    bolt = img(16, 16)
    for y in range(2, 14):
        w = 3 if y < 8 else 1
        x = 9 - (y * 2 // 5)
        rect(bolt, x, y, 5 - w, 1, C["gold"])
    icons["energy"] = bolt
    apple = img(16, 16)
    rect(apple, 4, 5, 8, 8, C["red"])
    rect(apple, 5, 4, 6, 1, C["red"])
    rect(apple, 8, 1, 1, 3, C["brown"])
    px(apple, 10, 3, C["grass"])
    icons["hunger"] = apple
    drop = img(16, 16)
    for y in range(3, 14):
        w = (y - 1) // 2
        rect(drop, 8 - w, y, w * 2, 1, C["water"])
    icons["hygiene"] = drop
    star = img(16, 16)
    for i in range(6):
        rect(star, 7 - i, 3 + i, 2 + i * 2, 1, C["gold"])
        rect(star, 6 - i, 3 + i, 4 + i * 2, 1, C["gold"])
    icons["fun"] = star
    phone = img(16, 16)
    rect(phone, 4, 1, 8, 14, C["ink"])
    rect(phone, 5, 2, 6, 12, C["blue"])
    rect(phone, 6, 3, 4, 8, C["water_light"])
    icons["phone"] = phone
    mp = img(16, 16)
    rect(mp, 1, 2, 14, 12, C["cream"])
    rect(mp, 3, 4, 4, 3, C["grass"])
    rect(mp, 9, 5, 4, 2, C["stone"])
    line(mp, 2, 12, 7, 8, C["red"])
    line(mp, 7, 8, 13, 11, C["red"])
    icons["map"] = mp
    job = img(16, 16)
    rect(job, 2, 5, 12, 9, C["brown"])
    rect(job, 5, 2, 6, 4, C["brown_dark"])
    rect(job, 2, 8, 12, 1, C["gold"])
    icons["job"] = job
    home = img(16, 16)
    for i in range(6):
        rect(home, 2 + i, 7 - i, 12 - i * 2, 2, C["red"])
    rect(home, 4, 8, 8, 6, C["cream"])
    rect(home, 7, 10, 2, 4, C["brown"])
    icons["home"] = home
    crime = img(16, 16)
    rect(crime, 3, 4, 10, 7, C["ink"])
    rect(crime, 4, 5, 3, 3, C["cream"]); rect(crime, 9, 5, 3, 3, C["cream"])
    px(crime, 5, 6, C["ink"]); px(crime, 10, 6, C["ink"])
    icons["crime"] = crime
    stars = img(16, 16)
    rect(stars, 7, 1, 2, 14, C["gold"])
    rect(stars, 1, 7, 14, 2, C["gold"])
    rect(stars, 4, 4, 8, 8, C["cream"])
    icons["star"] = stars
    for name, im in icons.items():
        save(im, "ui/icons/%s.png" % name)
    fog = img(64, 32)
    for y in range(32):
        a = int(60 + 50 * math.sin(y / 5.0))
        for x in range(64):
            fog.putpixel((x, y), (168, 178, 188, max(10, a)))
    save(fog, "weather/fog.png")


# ---------------------------------------------------------------- weather

def make_weather():
    for i in range(3):
        leaf = img(6, 6)
        for y in range(2, 6):
            for x in range(6 - y, y):
                px(leaf, x, y, (C["grass"], C["gold"], C["brown"])[i])
        px(leaf, 3, 1, C["grass_dark"])
        save(leaf, "weather/leaf_%d.png" % (i + 1))
    rain = img(4, 16)
    line(rain, 3, 0, 0, 15, C["water_light"])
    save(rain, "weather/rain_streak.png")
    splash = img(16, 8)
    for x in range(2, 14):
        if x % 2 == 0:
            px(splash, x, 6 - abs(8 - x) // 3, C["water_light"])
    save(splash, "weather/splash.png")
    night = img(8, 8)
    rect(night, 0, 0, 8, 8, (18, 24, 48, 105))
    save(night, "weather/night_tint.png")
    glow = img(64, 64)
    for y in range(64):
        for x in range(64):
            d = math.hypot(x - 32, y - 32)
            if d < 32:
                glow.putpixel((x, y), (255, 208, 120, int(120 * (1 - d / 32) ** 2)))
    save(glow, "weather/lamp_glow.png")
    flash = img(64, 64)
    for i in range(30):
        x = 6 + i * 2
        y = 6 + (i * 7) % 20
        rect(flash, x, y, 2, 6, (255, 255, 255, 210))
    save(flash, "weather/lightning.png")


# ---------------------------------------------------------------- previews

def make_previews():
    atlas = Image.open(os.path.join(ASSETS, "tileset.png"))
    tile = lambda n: atlas.crop(((n % 13) * 32, (n // 13) * 32, (n % 13) * 32 + 32, (n // 13) * 32 + 32))
    town = img(480, 320)
    for y in range(0, 320, 32):
        for x in range(0, 480, 32):
            town.paste(tile(0 if (x + y) % 96 else 1), (x, y))
    for x in range(0, 480, 32):
        town.paste(tile(7), (x, 160))
        town.paste(tile(8) if x % 96 else tile(9), (x, 176))
        town.paste(tile(7), (x, 192))
        town.paste(tile(10), (x, 128))
        town.paste(tile(13), (x, 224))
    for name, x in (("house", 24), ("shop", 190), ("office", 346)):
        b = Image.open(os.path.join(ASSETS, "buildings", name + ".png"))
        town.alpha_composite(b, (x, 40))
    for n, x in ((2, 120), (1, 300)):
        town.alpha_composite(Image.open(os.path.join(ASSETS, "props", ("tree_large" if n == 1 else "tree_small") + ".png")), (x, 104 if n == 1 else 118))
    town.alpha_composite(Image.open(os.path.join(ASSETS, "props", "lamp.png")), (170, 216))
    town.alpha_composite(Image.open(os.path.join(ASSETS, "props", "bench.png")), (110, 236))
    for i in range(4):
        sheet = Image.open(os.path.join(ASSETS, "people", "person_%02d.png" % (i + 1)))
        town.alpha_composite(sheet.crop((0, 0, 16, 24)), (80 + i * 52, 208))
    town = town.resize((960, 640), Image.NEAREST)
    save(town, "preview/town_day.png")
    dark = Image.new("RGB", (960, 640), (22, 28, 54))
    night = Image.blend(town.convert("RGB"), dark, 0.32).convert("RGBA")
    glow = Image.open(os.path.join(ASSETS, "weather", "lamp_glow.png")).resize((220, 220), Image.NEAREST)
    night.alpha_composite(glow, (170 * 2 - 90, 216 * 2 - 112))
    for i, x in enumerate((24, 190, 346)):
        glow_window = Image.open(os.path.join(ASSETS, "weather", "lamp_glow.png")).resize((72, 72), Image.NEAREST)
        night.alpha_composite(glow_window, (x * 2 + 40, 70))
    save(night, "preview/town_night.png")
    sheet = Image.open(os.path.join(ASSETS, "people", "person_01.png"))
    strip = img(4 * 64, 4 * 96)
    rect(strip, 0, 0, strip.width, strip.height, C["stone_dark"])
    for d in range(4):
        for f in range(4):
            frame = sheet.crop((f * 16, d * 24, f * 16 + 16, d * 24 + 24)).resize((64, 96), Image.NEAREST)
            strip.alpha_composite(frame, (f * 64, d * 96))
    save(strip, "preview/walk_cycle.png")


if __name__ == "__main__":
    make_tileset()
    make_buildings()
    make_people()
    make_props()
    make_vehicles()
    make_ui()
    make_weather()
    make_previews()
    with open(os.path.join(ASSETS, "palette.txt"), "w") as f:
        f.write("# Life 2D palette: 24 warm colours. Index, hex, name.\n")
        for i, (name, h) in enumerate(PAL):
            f.write("%02d #%s %s\n" % (i, h, name))
    print("art done: tiles, buildings, people, props, vehicles, UI, weather, previews")
