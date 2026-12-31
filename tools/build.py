#!/usr/bin/env python3
"""Builds the site's fonts and pictures from the game's own art (re-run after the art changes).
   python3 tools/build.py [--game ../TowerDefense]
   python3 tools/build.py icon                        only the icon (favicon.png and assets/img/icon*.webp, apple-touch-icon.png)
Fonts: WOFF2 subsets of the game's Oxanium and Saira Condensed (both OFL). Pictures: WebP at 1x and 2x.
Screenshots come from raw/shots/*.png (tools/capture.sh; raw/ is not tracked). Films: tools/media.sh."""
import glob, os, sys
from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
GAME = os.path.abspath(sys.argv[sys.argv.index("--game") + 1] if "--game" in sys.argv else os.path.join(ROOT, "..", "TowerDefense"))
OUT = os.path.join(ROOT, "assets")
# the towers that float beside the text on the start page: name on the site -> the game's picture (ui/art/tower)
TOWERS = {"blaster": "blaster_gatling", "tesla": "tesla", "missile": "missile", "lance": "lance", "nuke": "nuke_tsar", "gravity": "gravity",
          "cryo": "cryo", "mortar": "mortar", "flamer": "flamer"}


def webp(im, dst, widths, q=82):
    for i, w in enumerate(widths):
        r = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
        name = dst if i == 0 else dst.replace(".webp", "@2x.webp")
        os.makedirs(os.path.dirname(name), exist_ok=True)
        r.save(name, "WEBP", quality=q, method=6)


def fonts():
    from fontTools import subset
    latin = "--unicodes=U+0020-007E,U+00A0-00FF,U+2013-2026,U+00D7,U+2190,U+2192"
    for src, out in [("Oxanium.ttf", "oxanium.woff2"), ("SairaCondensed-SemiBold.ttf", "saira.woff2")]:
        subset.main([os.path.join(GAME, "assets/fonts", src), "--flavor=woff2", "--layout-features=*", latin,
                     "--output-file=" + os.path.join(OUT, "fonts", out)])


def icon():
    """The game's icon as a full square (the pages round its corners): since 2026-12-31 the visor, before that the Leviathan's face."""
    im = Image.open(os.path.join(GAME, "assets/icon/icon_1024.png")).convert("RGB")
    webp(im, os.path.join(OUT, "img/icon.webp"), [256, 512])
    im.resize((180, 180), Image.LANCZOS).save(os.path.join(OUT, "img/apple-touch-icon.png"))
    im.resize((64, 64), Image.LANCZOS).save(os.path.join(ROOT, "favicon.png"))


def images():
    for name, src in TOWERS.items():
        im = Image.open(os.path.join(GAME, "ui/art/tower", src + ".png")).convert("RGBA")
        im = im.crop(im.getbbox())
        side = max(im.size)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
        webp(sq, os.path.join(OUT, "img/towers", name + ".webp"), [160, 320], q=86)
    for s in sorted(glob.glob(os.path.join(ROOT, "raw/shots/*.png"))):
        webp(Image.open(s).convert("RGB"), os.path.join(OUT, "img/shots", os.path.splitext(os.path.basename(s))[0] + ".webp"), [443, 886], q=82)


def og():
    """The link preview, 1200x630: a frame of the header film with the game's name above the scene."""
    frame = os.path.join(ROOT, "raw/og_frame.png")
    if not os.path.exists(frame): return
    im = Image.open(frame).convert("RGB")
    w = round(im.width * 630 / im.height)
    im = im.resize((w, 630), Image.LANCZOS).crop(((w - 1200) // 2, 0, (w - 1200) // 2 + 1200, 630))
    font = ImageFont.truetype(os.path.join(GAME, "assets/fonts/Oxanium.ttf"), 128)
    font.set_variation_by_axes([800])
    glow = Image.new("RGB", im.size, (0, 0, 0))
    ImageDraw.Draw(glow).text((600, 26), "NEON RIFT", font=font, fill=(34, 230, 255), anchor="ma")
    im = ImageChops.screen(im, glow.filter(ImageFilter.GaussianBlur(16)))
    d = ImageDraw.Draw(im)
    d.text((600, 33), "NEON RIFT", font=font, fill=(255, 43, 214), anchor="ma")
    d.text((600, 26), "NEON RIFT", font=font, fill=(255, 255, 255), anchor="ma")
    im.save(os.path.join(OUT, "img/og.jpg"), quality=86, optimize=True)


if __name__ == "__main__":
    if "icon" in sys.argv[1:]: icon()                 # only the icon, after the game got a new one
    else: fonts(); icon(); images(); og()
    print("built into", OUT)
