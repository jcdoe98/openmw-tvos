"""Makes the shareable build's icon: a copy of Assets.xcassets with "Silt Strider" lettered on the icon's front layer
(so it moves with the parallax) and on the Top Shelf images, in Mystic Cards, the Morrowind-style font OpenMW ships.
The lettering also tells the shareable build apart from the personal one on the TV.
usage: <python with Pillow> letter.py <Assets.xcassets> <Assets-share.xcassets> <font.ttf>"""
import os, shutil, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

src, dst, font_path = sys.argv[1:4]
TEXT = "Silt Strider"  # the project name (2026-12-06; was "Morrowind", Bethesda's name)
SUBTITLE = "powered by OpenMW"  # credit, smaller, under the name
FILL = (236, 214, 160, 255)  # bone/parchment, like the game's menu text


def letter(path, height_frac, top_frac, text_line=TEXT):
    img = Image.open(path).convert("RGBA")
    w, h = img.size
    size = int(h * height_frac)
    font = ImageFont.truetype(font_path, size)
    left, top, right, bottom = font.getbbox(text_line)
    x = (w - (right - left)) // 2 - left
    y = int(h * top_frac) - top
    # soft dark shadow so the letters read over the bright sky
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).text((x, y + size // 20), text_line, font=font, fill=(20, 8, 0, 220))
    shadow = shadow.filter(ImageFilter.GaussianBlur(size / 12))
    text = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(text).text((x, y), text_line, font=font, fill=FILL, stroke_width=max(1, size // 40),
                              stroke_fill=(60, 30, 10, 255))
    out = Image.alpha_composite(Image.alpha_composite(img, shadow), text)
    out.save(path)


shutil.rmtree(dst, ignore_errors=True)
shutil.copytree(src, dst)
brand = os.path.join(dst, "App Icon & Top Shelf Image.brandassets")
for root, _, files in os.walk(brand):
    for f in files:
        if not f.endswith(".png"):
            continue
        p = os.path.join(root, f)
        if "Front.imagestacklayer" in root.split(os.sep):
            letter(p, 0.19, 0.08)
            letter(p, 0.075, 0.30, SUBTITLE)
        elif os.path.basename(root).startswith("Top Shelf"):
            letter(p, 0.16, 0.08)
            letter(p, 0.065, 0.27, SUBTITLE)
print("lettered", dst)
