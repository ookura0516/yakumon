"""Regenerate Yakumon store assets WITHOUT the gold check badge.

Google Play flagged the circular check badge on the app icon and feature
graphic as a performance/ranking/award claim (metadata policy). This script
rebuilds both assets keeping only the teal gradient + white capsule, which
plainly represents a pharmacy/medicine study app and carries no such claim.

Outputs:
  - assets/icon/icon.png        (1024, in-app / source icon)
  - tool/play_icon_512.png      (512, Play hi-res store icon)
  - tool/play_feature_graphic.png (1024x500 Play feature graphic)
"""
from PIL import Image, ImageDraw, ImageFilter

S = 1024
TOP = (18, 140, 116)     # kBrand-ish bright teal
BOTTOM = (10, 90, 74)    # kBrandDark


def gradient(size, top, bottom):
    """Vertical gradient RGB image."""
    w, h = size
    img = Image.new("RGB", (w, h), bottom)
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / h
        r = int(top[0] + (bottom[0] - top[0]) * t)
        g = int(top[1] + (bottom[1] - top[1]) * t)
        b = int(top[2] + (bottom[2] - top[2]) * t)
        d.line([(0, y), (w, y)], fill=(r, g, b))
    return img


def capsule(length, thick, c_left, c_right):
    """Two-tone rounded capsule (RGBA)."""
    cap = Image.new("RGBA", (length, thick), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cap)
    cd.rectangle([0, 0, length // 2, thick], fill=c_left)
    cd.rectangle([length // 2, 0, length, thick], fill=c_right)
    mask = Image.new("L", (length, thick), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([0, 0, length - 1, thick - 1], radius=thick // 2,
                         fill=255)
    cap.putalpha(mask)
    # center seam
    cd.line([(length // 2, 8), (length // 2, thick - 8)],
            fill=(20, 80, 70, 70), width=5)
    # faint top gloss
    cd.rounded_rectangle([thick * 0.55, thick * 0.22, length - thick * 0.55,
                          thick * 0.34], radius=thick * 0.06,
                         fill=(255, 255, 255, 46))
    return cap


def place(base, cap, angle, cx, cy):
    rot = cap.rotate(angle, expand=True, resample=Image.BICUBIC)
    shadow = Image.new("RGBA", rot.size, (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 80), (0, 0), rot.split()[3])
    shadow = shadow.filter(ImageFilter.GaussianBlur(14))
    base.paste(shadow, (int(cx - rot.width / 2) + 8,
                        int(cy - rot.height / 2) + 16), shadow)
    base.paste(rot, (int(cx - rot.width / 2), int(cy - rot.height / 2)), rot)


def build_icon():
    img = gradient((S, S), TOP, BOTTOM)
    # white + mint capsule, centered, tilted (no badge)
    L, T = 660, 250
    cap = capsule(L, T, (255, 255, 255, 255), (214, 240, 232, 255))
    place(img, cap, -32, S * 0.50, S * 0.50)
    return img


def rounded(img, radius):
    """Return RGBA copy of img with rounded corners."""
    img = img.convert("RGBA")
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, img.size[0] - 1, img.size[1] - 1], radius=radius, fill=255)
    img.putalpha(mask)
    return img


def build_feature(icon_1024):
    W, H = 1024, 500
    # teal gradient background, slightly lighter than the tile
    bg = gradient((W, H), (58, 128, 112), (24, 96, 82))
    # centered rounded icon tile with soft shadow
    tile_px = 360
    tile = rounded(icon_1024.resize((tile_px, tile_px), Image.LANCZOS),
                   radius=int(tile_px * 0.22))
    cx, cy = W // 2, H // 2
    x, y = cx - tile_px // 2, cy - tile_px // 2
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 110), (x, y + 16), tile.split()[3])
    shadow = shadow.filter(ImageFilter.GaussianBlur(24))
    bg = bg.convert("RGBA")
    bg.alpha_composite(shadow)
    bg.alpha_composite(tile, (x, y))
    return bg.convert("RGB")


icon = build_icon()
icon.save("assets/icon/icon.png")
icon.resize((512, 512), Image.LANCZOS).save("tool/play_icon_512.png")
build_feature(icon).save("tool/play_feature_graphic.png")
print("wrote assets/icon/icon.png (1024)")
print("wrote tool/play_icon_512.png (512)")
print("wrote tool/play_feature_graphic.png (1024x500)")
