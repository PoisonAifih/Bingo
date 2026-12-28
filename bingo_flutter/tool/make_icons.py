"""Draws the app icon (balls B11, B14 and O66) in every Android and iOS size.

Run from bingo_flutter: python tool/make_icons.py   (needs Pillow 13; 9.5 draws these fonts blank)
"""
import json
import math
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
IOS = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
BACKGROUND = "#FFC93C"
INK = "#323232"
SIZE = 2048  # Working size; everything is scaled down from here.


def font(name, size):
    return ImageFont.truetype(str(ROOT / "assets/fonts" / name), round(size))


def ball(letter, number, diameter):
    image = Image.open(ROOT / f"assets/images/{letter}.png").convert("RGBA")
    image = image.crop((100, 40, 800, 740)).resize((diameter, diameter), Image.LANCZOS)
    draw = ImageDraw.Draw(image)
    middle = diameter / 2
    draw.text((middle, diameter * 0.345), letter, INK, font("BaksoSapi.otf", diameter * 0.19), "mm")
    draw.text((middle, diameter * 0.555), str(number), INK, font("excelsiorcomics.ttf", diameter * 0.36), "mm")
    return image


def cluster(size, radius):
    """Three overlapping balls that fit a circle of `radius` around the centre."""
    image = Image.new("RGBA", (size, size))
    ball_radius = radius * 0.50
    distance = radius * 0.46
    for letter, number, angle in (("B", 11, 210), ("B", 14, 330), ("O", 66, 90)):
        x = size / 2 + distance * math.cos(math.radians(angle))
        y = size / 2 - radius * 0.09 + distance * math.sin(math.radians(angle))
        one = ball(letter, number, round(ball_radius * 2))
        image.alpha_composite(one, (round(x - ball_radius), round(y - ball_radius)))
    return image


def save(image, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.resize((size, size), Image.LANCZOS).save(path)


# Android crops adaptive icons; only the middle 66 of 108 units are always visible.
foreground = cluster(SIZE, SIZE * 33 / 108)
full = Image.new("RGBA", (SIZE, SIZE), BACKGROUND)
full.alpha_composite(cluster(SIZE, SIZE * 0.47))
rounded = Image.new("RGBA", (SIZE, SIZE))
mask = Image.new("L", (SIZE, SIZE))
ImageDraw.Draw(mask).rounded_rectangle((0, 0, SIZE - 1, SIZE - 1), SIZE * 0.2, 255)
rounded.paste(full, mask=mask)

for density, scale in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    save(rounded, RES / f"mipmap-{density}/ic_launcher.png", round(48 * scale))
    save(foreground, RES / f"mipmap-{density}/ic_launcher_foreground.png", round(108 * scale))

(RES / "mipmap-anydpi-v26").mkdir(exist_ok=True)
(RES / "mipmap-anydpi-v26/ic_launcher.xml").write_text(
    """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
""", newline="\n")
(RES / "values/colors.xml").write_text(
    f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">{BACKGROUND}</color>
</resources>
""", newline="\n")

# iOS rejects icons with transparency, and rounds the corners itself.
for entry in json.loads((IOS / "Contents.json").read_text())["images"]:
    points = float(re.match(r"[\d.]+", entry["size"]).group())
    save(full.convert("RGB"), IOS / entry["filename"], round(points * int(entry["scale"][0])))
