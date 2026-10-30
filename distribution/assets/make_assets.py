#!/usr/bin/env python3
"""Generate the store/TV artwork for MomosLauncher.

Reproducible on purpose: the day the accent colour changes, run this again instead of hunting
for a Photoshop file. No external fonts needed beyond DejaVu (present on any Debian/Ubuntu).

    python3 distribution/assets/make_assets.py

Produces, next to this script:
  icon-512.png        512x512, square, for Aptoide / Play / landing page
  banner-320x180.png  320x180, the Android TV launcher banner (required by the leanback spec)
  tv-banner-1920.png  1920x1080 wordmark, for the landing page header if wanted
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).parent
BG = (11, 15, 20)          # same dark as the landing page
ACCENT = (90, 200, 250)    # #5AC8FA
DIM = (139, 155, 176)
WHITE = (232, 238, 245)

FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FONT_REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


def vertical_gradient(size: tuple[int, int], top: tuple[int, int, int],
                      bottom: tuple[int, int, int]) -> Image.Image:
    w, h = size
    img = Image.new("RGB", size, top)
    draw = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        draw.line(
            [(0, y), (w, y)],
            fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)),
        )
    return img


def mark(size: int, glyph: str = "M") -> Image.Image:
    """The app mark: a rounded tile, a soft glow and one big letter."""
    scale = 4  # draw large, downscale: cheap anti-aliasing
    s = size * scale
    tile = vertical_gradient((s, s), (24, 36, 50), BG).convert("RGBA")

    # rounded corners
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, s - 1, s - 1], radius=int(s * 0.22), fill=255)
    tile.putalpha(mask)

    # One clean frame, one soft glow. The first version stacked six concentric outlines and
    # looked like a vibrating CRT at launcher size - fewer, heavier lines survive a TV screen.
    frame = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    fdraw = ImageDraw.Draw(frame)
    inset = int(s * 0.13)
    fdraw.rounded_rectangle(
        [inset, inset, s - inset, s - inset],
        radius=int(s * 0.10), outline=ACCENT, width=max(3, int(s * 0.012)))

    glow = frame.filter(ImageFilter.GaussianBlur(radius=s * 0.02))
    tile.alpha_composite(glow)
    tile.alpha_composite(glow)   # twice: visible but not loud
    tile.alpha_composite(frame)

    draw = ImageDraw.Draw(tile)
    f = font(FONT_BOLD, int(s * 0.44))
    box = draw.textbbox((0, 0), glyph, font=f)
    draw.text(
        ((s - (box[2] - box[0])) / 2 - box[0],
         (s - (box[3] - box[1])) / 2 - box[1] - int(s * 0.06)),
        glyph, font=f, fill=ACCENT,
    )
    # TV stand: a wider bar and a clear foot, so it still reads at 48 px.
    bar_y = int(s * 0.795)
    draw.rounded_rectangle(
        [int(s * 0.34), bar_y, int(s * 0.66), bar_y + int(s * 0.028)],
        radius=int(s * 0.012), fill=DIM)
    draw.rounded_rectangle(
        [int(s * 0.455), bar_y + int(s * 0.028), int(s * 0.545), bar_y + int(s * 0.075)],
        radius=int(s * 0.012), fill=DIM)

    return tile.resize((size, size), Image.LANCZOS)


def icon(path: Path) -> None:
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    img.alpha_composite(mark(512), (0, 0))
    img.save(path)
    print(f"{path.name}: {img.size[0]}x{img.size[1]}")


def banner(path: Path, size: tuple[int, int] = (320, 180)) -> None:
    w, h = size
    img = vertical_gradient((w, h), (18, 26, 36), BG).convert("RGBA")
    tile = mark(int(h * 0.62))
    img.alpha_composite(tile, (int(w * 0.045), (h - tile.size[1]) // 2))

    draw = ImageDraw.Draw(img)
    x = int(w * 0.045) + tile.size[1] + int(w * 0.05)
    right_margin = int(w * 0.10)
    # 0.92: textlength under-reports the rendered width slightly; the reminder costs nothing.
    avail = int((w - x - right_margin) * 0.92)

    def fit(text: str, size: int, path_font: str) -> tuple[ImageFont.FreeTypeFont, float]:
        """Shrink until it fits. A 320 px banner forgives nothing: text that runs off the edge
        is the first thing a reviewer sees (learned on the first render of this file)."""
        while size > 8:
            f = font(path_font, size)
            width = draw.textlength(text, font=f)
            if width <= avail:
                return f, width
            size -= 1
        f = font(path_font, 8)
        return f, draw.textlength(text, font=f)

    f1, w1 = fit("MomosLauncher", int(h * 0.16), FONT_BOLD)
    f2, _ = fit("fast · quiet · remote-first", int(h * 0.08), FONT_REG)
    total = w1
    left = x + max(0, (avail - total) // 2)
    top = int(h * 0.36)
    draw.text((left, top), "Momos", font=f1, fill=WHITE)
    mw = draw.textlength("Momos", font=f1)
    draw.text((left + mw, top), "Launcher", font=f1, fill=ACCENT)
    draw.text((left, top + int(h * 0.20)), "fast · quiet · remote-first", font=f2, fill=DIM)
    img.convert("RGB").save(path)
    print(f"{path.name}: {w}x{h}")


def wide(path: Path) -> None:
    w, h = 1920, 1080
    img = vertical_gradient((w, h), (14, 20, 28), BG).convert("RGBA")
    tile = mark(360)
    img.alpha_composite(tile, ((w - 360) // 2, int(h * 0.22)))
    draw = ImageDraw.Draw(img)
    f1 = font(FONT_BOLD, 96)
    f2 = font(FONT_REG, 40)
    text = "MomosLauncher"
    tw = draw.textlength(text, font=f1)
    draw.text(((w - tw) / 2, int(h * 0.60)), text, font=f1, fill=WHITE)
    sub = "a fast, quiet launcher for Android TV"
    sw = draw.textlength(sub, font=f2)
    draw.text(((w - sw) / 2, int(h * 0.70)), sub, font=f2, fill=DIM)
    img.convert("RGB").save(path)
    print(f"{path.name}: {w}x{h}")


if __name__ == "__main__":
    icon(HERE / "icon-512.png")
    banner(HERE / "banner-320x180.png")
    wide(HERE / "tv-banner-1920.png")
