"""Draw the app icon: one can of paint with a blank label slipping off it. Needs Pillow.

Run from the repository root: python3 Tools/make-icon.py
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path("App/LooseLabels/Assets.xcassets/AppIcon.appiconset")
SIZE = 1024
SCALE = 2
WALL, METAL, DARK_METAL, SHELF = "#dee0e1", "#b7bdc2", "#8b9396", "#50565a"
PAINT, PAPER, INK = "#016a99", "#ffffff", "#1b1d1e"  # Ridgway's Peacock Blue


def draw() -> Image.Image:
    size = SIZE * SCALE
    unit = size / 1024
    image = Image.new("RGB", (size, size), WALL)
    pen = ImageDraw.Draw(image)

    def box(*edges: float) -> list[float]:
        return [edge * unit for edge in edges]

    pen.rectangle(box(0, 846, 1024, 1024), fill=SHELF)
    pen.rounded_rectangle(box(212, 168, 812, 240), 18 * unit, fill=METAL)
    pen.rectangle(box(236, 240, 788, 812), fill=PAINT)
    pen.rounded_rectangle(box(212, 800, 812, 846), 12 * unit, fill=DARK_METAL)

    label = Image.new("RGBA", (size, size))
    ink = ImageDraw.Draw(label)
    ink.rounded_rectangle(box(272, 420, 752, 660), 14 * unit, fill=PAPER)
    ink.rounded_rectangle(box(322, 486, 632, 530), 8 * unit, fill=INK)
    ink.rounded_rectangle(box(322, 566, 502, 594), 8 * unit, fill=DARK_METAL)
    label = label.rotate(-13, resample=Image.BICUBIC, center=(290 * unit, 440 * unit))
    shadow = Image.new("RGBA", label.size)
    shadow.putalpha(label.getchannel("A").point(lambda alpha: alpha * 70 // 255))
    small = shadow.resize((size // 4, size // 4)).filter(ImageFilter.GaussianBlur(3.5 * unit))
    image.paste(small.resize(label.size), (0, round(10 * unit)), small.resize(label.size))
    image.paste(label, (0, 0), label)
    return image.resize((SIZE, SIZE), Image.LANCZOS)


def mac(icon: Image.Image) -> Image.Image:
    """The Mac shape: a rounded square inside a clear margin."""
    side, margin = 824, 100
    mask = Image.new("L", (side * 4, side * 4))
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, side * 4, side * 4], 185 * 4, fill=255)
    out = Image.new("RGBA", (SIZE, SIZE))
    out.paste(icon.resize((side, side), Image.LANCZOS), (margin, margin), mask.resize((side, side), Image.LANCZOS))
    return out


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    icon = draw()
    icon.save(OUT / "icon-1024.png")
    images = [{"filename": "icon-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}]
    desktop = mac(icon)
    for points in (16, 32, 128, 256, 512):
        for scale in (1, 2):
            name = f"mac-{points}@{scale}x.png"
            desktop.resize((points * scale, points * scale), Image.LANCZOS).save(OUT / name)
            images.append({"filename": name, "idiom": "mac", "scale": f"{scale}x", "size": f"{points}x{points}"})
    contents = {"images": images, "info": {"author": "xcode", "version": 1}}
    (OUT / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")


main()
