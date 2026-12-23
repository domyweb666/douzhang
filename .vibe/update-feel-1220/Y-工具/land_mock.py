"""照 UI/LandBrush*.swift、LandLivePaint.swift 同樣的畫法畫一張地圖，本機就能看（編不了 Swift 時用）。

用法（在 worktree 根目錄）：
    python .vibe/update-feel-1220/Y-工具/land_mock.py 地圖.png     淺色深色並排
    python .vibe/update-feel-1220/Y-工具/land_mock.py 新圖.png --mixes   21 張新圖，上淺下深
顏色讀 Design/TokensLand.swift，圖讀 UI/PixelArt*.swift；走過哪些格由 land_mock.mjs 用原型的規則產生。
"""

import json
import math
import re
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

import sprite_sheet as sheet

SIDE, OUT, SIZE, HOME = 24, 1, 11, 60
AROUND = [(0, -1), (1, 0), (0, 1), (-1, 0)]
MASK = 0xFFFFFFFF


def dyes(dark):
    text = (sheet.ROOT / "Design" / "TokensLand.swift").read_text(encoding="utf-8")
    found = re.findall(r"\.(\w+): TintPair\(0x(\w{6}), 0x(\w{6})\)", text)
    return {key: tuple(bytes.fromhex(deep if dark else light)) for key, light, deep in found}


class Brush:
    def __init__(self, dark, seed, wide, tall):
        self.image = Image.new("RGB", (wide, tall))
        self.draw = ImageDraw.Draw(self.image)
        self.dye, self.ink, self.seed = dyes(dark), sheet.palette(dark), seed
        self.art = {(group, name): rows for group, name, rows in sheet.sprites(None)}

    def value(self, index, salt):
        total = ((index + 1) * 374761393 + (salt + 7) * 668265263 + self.seed * 69069) & MASK
        mixed = ((total ^ (total >> 13)) * 1274126177) & MASK
        return mixed ^ (mixed >> 16)

    def roll(self, index, salt, count):
        return self.value(index, salt) * count >> 32

    def share(self, index, salt):
        return self.value(index, salt) / 4294967296

    def box(self, key, x, y, wide, tall):
        self.draw.rectangle([x, y, x + wide - 1, y + tall - 1], fill=self.dye[key])

    def stamp(self, group, name, x, y, flat=None):
        rows = self.art[(group, name)]
        left, top = x - len(rows[0]) // 2, y - len(rows)
        for down, row in enumerate(rows):
            for across, key in enumerate(row):
                if key in self.ink:
                    fill = self.dye[flat] if flat else self.ink[key]
                    self.draw.point([left + across, top + down], fill=fill)

    def cross(self, key, center, x, y):
        self.box(key, x - 1, y, 3, 1)
        self.box(key, x, y - 1, 1, 3)
        self.box(center, x, y, 1, 1)

    def puffs(self, key, index, x, y, count, room, shape):
        for turn in range(count):
            left, top = self.roll(index, 70 + turn, room[0]), self.roll(index, 80 + turn, room[1])
            for one in shape:
                self.box(key, x + left + one[0], y + top + one[1], one[2], one[3])

    def cloud(self, index, x, y):
        self.box("cloud", x, y, SIDE, SIDE)
        self.puffs("cloudPuff", index, x, y, 3, (14, 18), [(1, 0, 8, 4), (0, 1, 10, 2)])

    def fog(self, index, bio, edge, x, y):
        self.box("mist" if edge else "deep", x, y, SIDE, SIDE)
        self.puffs("mistPuff" if edge else "deepPuff", index, x, y, 4, (16, 18), [(1, 0, 6, 4), (0, 1, 8, 2)])
        if not edge:
            return
        if bio == "forest":
            self.stamp("SceneryMore", "pine", x + 8, y + 19, "ghost")
            self.stamp("SceneryMore", "pine", x + 17, y + 21, "ghost")
        elif bio == "mountain":
            self.stamp("Places", "mountain", x + 12, y + 19, "ghost")
        else:
            river = [(4, 9, 7, 1), (10, 12, 9, 1), (5, 15, 8, 1)]
            grass = [(6, 15, 1, 3), (8, 14, 1, 4), (15, 10, 1, 3), (17, 9, 1, 4)]
            for one in river if bio == "river" else grass:
                self.box("ghost", x + one[0], y + one[1], one[2], one[3])

    def ground(self, index, tile, near, x, y):
        bio = tile["bio"]
        base = "meadow" if bio == "river" else bio
        self.box(base, x, y, SIDE, SIDE)
        for turn in range(7):
            self.box(base + "Speck", x + self.roll(index, turn, 22), y + self.roll(index, turn + 20, 22), 2, 1)
        if bio == "river":
            for key, inset in [("bank", 4), ("water", 6)]:
                long, reach = SIDE - inset * 2, inset + 1
                short, far = long - 2, SIDE - reach
                self.box(key, x + inset, y + reach, long, short)
                self.box(key, x + reach, y + inset, short, long)
                arms = [(reach, 0, short, reach), (far, reach, reach, short), (reach, far, short, reach), (0, reach, reach, short)]
                for arm, one in zip(arms, near):
                    if one and one["open"] and one["bio"] == "river":
                        self.box(key, x + arm[0], y + arm[1], arm[2], arm[3])
            self.box("shine", x + 8, y + 10, 4, 1)
            self.box("shine", x + 12, y + 15, 3, 1)
        way = tile.get("way")
        if way:
            east, south = way
            for turn in range(4):
                ahead, sway = (turn * 2 - 3) * 5, 4 if turn % 2 else -4
                left, top = (22 + east * ahead - south * sway + 1) // 2, (22 + south * ahead + east * sway + 1) // 2
                self.box("track", x + left, y + top, 2, 2 if east and not south else 3)
        if index != HOME and tile["kind"] in ("sight", "track") and not way and not tile.get("got"):
            if bio == "forest":
                self.stamp("SceneryMore", "pine", x + 7, y + 17)
                pine = self.share(index, 40) < 0.5
                self.stamp("SceneryMore" if pine else "Scenery", "pine" if pine else "tree", x + 16, y + 22)
            if bio == "mountain":
                peak = self.share(index, 41) < 0.6
                self.stamp("Places" if peak else "Scenery", "mountain" if peak else "rock", x + 12, y + (19 if peak else 18))
            if bio == "meadow":
                for turn in range(4):
                    self.cross("petal", "gold", x + 3 + self.roll(index, 50 + turn, 17), y + 4 + self.roll(index, 60 + turn, 15))
        for (dx, dy), one in zip(AROUND, near):
            if one is None or one["open"]:
                continue
            for along in range(0, SIDE, 3):
                depth = 1 + self.roll(index * 5 + along, dx * 2 + dy + 90, 4)
                far = SIDE - depth
                if dx == 0:
                    self.box("mist", x + along, y + (0 if dy < 0 else far), 3, depth)
                else:
                    self.box("mist", x + (0 if dx < 0 else far), y + along, depth, 3)

    def sign(self, kind, index, frame, x, y):
        beat = frame + index * 3
        if kind == "smoke":
            for puff in range(3):
                age = (beat + puff * 10) % 30
                wide, sway = 2 + age // 10, round(math.sin((age / 2 + puff) / 2) * 2)
                self.box("smokeThin" if age > 20 else "smoke", x + 11 + sway, y + 18 - age // 2, wide, wide)
        if kind == "glow":
            for spark in range(5):
                if (beat + spark * 5) % 12 < 8:
                    self.cross("gold", "petal", x + 5 + self.roll(index, 100 + spark, 14), y + 5 + self.roll(index, 110 + spark, 13))
        if kind == "sound":
            for note in range(2):
                left, top = x + 6 + note * 8, y + 10 - note * 2 + (beat // 4 + note) % 3
                for one in [(0, 0, 1, 6), (-2, 5, 3, 2), (1, 0, 2, 1), (3, 1, 1, 2)]:
                    self.box("tune", left + one[0], top + one[1], one[2], one[3])
        if kind == "shadow":
            for left, top, wide in [(9, 4, 5), (7, 5, 9), (6, 6, 11), (5, 7, 13), (4, 9, 15), (3, 11, 17), (2, 14, 19)]:
                self.box("shadow", x + left, y + top, wide, 19 - top)
            self.box("gold", x + 8, y + 10, 2, 2)
            self.box("gold", x + 13, y + 10, 2, 2)


def land(dark, state, frame=1):
    count = SIZE + OUT * 2
    brush = Brush(dark, state["seed"], count * SIDE, count * SIDE)
    tiles = state["tiles"]

    def at(x, y):
        return tiles[y * SIZE + x] if 0 <= x < SIZE and 0 <= y < SIZE else None

    def spot(index):
        return (index % SIZE + OUT) * SIDE, (index // SIZE + OUT) * SIDE

    for row in range(-OUT, SIZE + OUT):
        for col in range(-OUT, SIZE + OUT):
            tile, x, y = at(col, row), (col + OUT) * SIDE, (row + OUT) * SIDE
            index = row * SIZE + col
            if tile is None:
                brush.cloud((row + 9) * 40 + col, x, y)
            elif tile["open"]:
                brush.ground(index, tile, [at(col + dx, row + dy) for dx, dy in AROUND], x, y)
            else:
                brush.fog(index, tile["bio"], tile["edge"], x, y)
    groups = {name: group for group, name in brush.art if group.startswith("Finds")}
    for index, tile in enumerate(tiles):
        x, y = spot(index)
        if not tile["open"]:
            if tile.get("sign"):
                brush.sign(tile["sign"], index, frame, x, y)
        elif index == HOME:
            brush.stamp("Keeps", "riverFlag", x + 17, y + 11)
            brush.stamp("Smalls", "tent", x + 7, y + 12)
            brush.stamp("Scenery", "campfire", x + 16, y + 22)
        elif tile["kind"] == "base":
            brush.stamp("Smalls", "tent", x + 12, y + 20)
        elif tile.get("got"):
            brush.stamp(groups[tile["got"]], tile["got"], x + 12, y + 20)
    if state["target"] >= 0:
        x, y = spot(state["target"])
        for step in range(SIDE):
            if (step + frame // 2) % 6 < 4:
                for left, top in [(step, 0), (23, step), (23 - step, 23), (0, 23 - step)]:
                    brush.box("gold", x + left, y + top, 1, 1)
        a, b = spot(state["next"])
        dx, dy = x - a, y - b
        for turn in range(1, (abs(dx) + abs(dy)) // 8):
            gone = turn * 8
            east = min(gone, abs(dx)) * (1 if dx > 0 else -1)
            south = max(0, gone - abs(dx)) * (1 if dy > 0 else -1)
            brush.box("gold", a + 11 + east, b + 11 + south, 2, 2)
        brush.stamp("Scenery", "flag", x + 13, y + 17)
    x, y = spot(HOME)
    folk = [("Spirits", "villager"), ("Spirits", "farmer"), ("Folk", "smith"), ("Folk", "scholar")]
    for seat, (left, foot) in enumerate([(1, 23), (23, 23), (-7, 20), (31, 20), (8, 27), (16, 28), (38, 25)][: state["folk"]]):
        brush.stamp(*folk[seat % 4], x + left, y + foot)
    return brush.image


def mixes(path):
    names = re.findall(r"\.(\w+): Entry\(\s*name: \"(.*?)\"", (sheet.ROOT / "Design" / "WordsMixLines.swift").read_text(encoding="utf-8"))
    table = dict(re.findall(r"\.(\w+): PixelArtMixes\.(\w+)", (sheet.ROOT / "UI" / "PixelArtTrips.swift").read_text(encoding="utf-8")))
    art = {name: rows for group, name, rows in sheet.sprites("PixelArtMixes")}
    items = [(label, art[table[key]]) for key, label in names if key in table]
    zoom, per = 9, 7
    wide, tall = 18 * zoom, 17 * zoom
    lines = -(-len(items) // per)
    image = Image.new("RGB", (wide * per, tall * lines * 2))
    draw = ImageDraw.Draw(image)
    font = ImageFont.truetype("msjh.ttc", 18)
    for half, dark in enumerate([False, True]):
        inks, base = sheet.palette(dark), half * lines * tall
        draw.rectangle([0, base, wide * per, base + lines * tall], fill=dyes(dark)["meadow"])
        for turn, (label, rows) in enumerate(items):
            left = turn % per * wide + (wide - len(rows[0]) * zoom) // 2
            top = base + (turn // per + 1) * tall - 4 * zoom - len(rows) * zoom
            for y, row in enumerate(rows):
                for x, key in enumerate(row):
                    if key in inks:
                        draw.rectangle([left + x * zoom, top + y * zoom, left + x * zoom + zoom - 1, top + y * zoom + zoom - 1], fill=inks[key])
            mid = turn % per * wide + wide // 2
            draw.text((mid, base + (turn // per + 1) * tall - 2 * zoom), label, font=font, anchor="mm", fill=(255, 255, 255) if dark else (30, 25, 30))
    image.save(path)
    print(len(items), "張 →", path)


def main():
    path = sys.argv[1]
    if "--mixes" in sys.argv:
        return mixes(path)
    out = subprocess.run(["node", str(Path(__file__).with_name("land_mock.mjs"))], capture_output=True, text=True, check=True).stdout
    state, zoom = json.loads(out), 3
    pair = [land(dark, state) for dark in (False, True)]
    wide, tall = pair[0].size
    image = Image.new("RGB", (wide * 2 + 8, tall), (128, 128, 128))
    image.paste(pair[0], (0, 0))
    image.paste(pair[1], (wide + 8, 0))
    image.resize((image.width * zoom, image.height * zoom), Image.NEAREST).save(path)
    print("→", path)


if __name__ == "__main__":
    main()
