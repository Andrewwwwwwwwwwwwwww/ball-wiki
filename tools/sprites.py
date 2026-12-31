# python -I tools/sprites.py [game folder]
import json
import re
import shutil
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "knights"
text = (GAME / "src/shared/Sprites.luau").read_text(encoding="utf-8")
colors = {(a or b): c for a, b, c in re.findall(r'^\t(?:\["(.)"\]|(\w)) = "([0-9a-f]{6})"', text, re.M)}
palettes = [dict(re.findall(r'(\w) = "([0-9a-f]{6})"', row)) for row in re.search(r"Sprites\.Palettes = \{\n(.*?)\n\}", text, re.S).group(1).splitlines()]
art = {name: re.findall(r'"([^"]*)"', body) for name, body in re.findall(r'^\t(\w+) = \{\n((?:\t\t"[^"]*",\n)+)\t\},', text, re.M)}
data = json.loads((ROOT / "src/data/game.json").read_text(encoding="utf-8"))
OUT = ROOT / "public/art"

# used directly by the pages
MORE = (
    "Key Coin Gem FanToken Shard Potion SkillBook ClassExp Feather CrystalBall GuildCoin Scroll Ticket DuelTicket Hourglass "
    "ChestClosed ChestOpen Crown Fist Medal Flag Trophy People Gift Hammer Clock TabLock Tick BadgeStar BadgeHeart RoughStone Seat Pickaxe "
    "CoinBag GuildBanner GuildHall GuildTemple GuildShop GuildCave Tent BossColossus Castle House Oak Pine Bush Cloud Torch Banner "
    "Ore Dust Errand Anvil Igloo Snowman Volcano SkyDragon1 TabPvP TabClass TabUpgrades TabGuild TabShop TabDungeons Barrel Dummy Target Squire Portrait"
).split()


def png(path, rows, swap=None, shade=None, rarity=3):
    known = colors | palettes[rarity - 1]
    height, width = len(rows), len(rows[0])
    raw = bytearray()
    for row in rows:
        raw.append(0)
        for key in row:
            if key == ".":
                raw += b"\0\0\0\0"
            else:
                raw += bytes.fromhex((swap or {}).get(key, known[key]))
                raw.append(round(255 * (1 - (shade or {}).get(key, 0))))

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )
    return [width, height]


names = set(MORE)
rarity = {item["art"]: item["rarity"] for slot in data["gear"] for item in slot["items"]}
rarity |= {each["sprite"]: 1 for each in data["classes"]}
swaps = {}


def collect(value):
    if isinstance(value, dict):
        for key, inner in value.items():
            if key in ("art", "icon", "sprite") and isinstance(inner, str) and inner in art:
                names.add(inner)
            collect(inner)
    elif isinstance(value, list):
        for inner in value:
            collect(inner)


collect(data)
for gem in data["gems"]["kinds"]:
    swaps[gem["art"]] = (gem["shape"], gem["swap"], None)
for name, skin in json.loads((ROOT / "src/data/skins.json").read_text(encoding="utf-8")).items():
    art[name] = skin["rows"]
    swaps[name] = (name, skin["colors"], None)
SHADE = {"K": 0.74, "0": 0.5, "8": 0.4, "G": 0.15, "O": 0.15, "X": 0.15, "Y": 0.15, "N": 0.15}
for kind, options in data["looks"].items():
    for option in options:
        if kind == "costume" and option["art"]:
            swaps[option["art"]] = (option["art"], option["swap"], None)
        elif option["art"] and kind != "face":
            swaps[option["art"]] = (option["art"], {"K": "000000", "0": "000000"} if kind == "pattern" else {}, SHADE)

shutil.rmtree(OUT, ignore_errors=True)
OUT.mkdir(parents=True)
sizes = {}
for name in sorted(names - set(swaps)):
    sizes[name] = png(OUT / f"{name}.png", art[name], rarity=rarity.get(name, 3))
for name, (source, swap, shade) in swaps.items():
    sizes[name] = png(OUT / f"{name}.png", art[source], swap, shade)
(ROOT / "src/data/art.json").write_text(json.dumps(sizes, indent=1, sort_keys=True) + "\n", encoding="utf-8")
print(len(sizes), "pictures")
