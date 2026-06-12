"""ヤクモン のアプリアイコンを生成する。
ティールの背景に白いカプセル（薬）と金のチェック（正解・合格）を配し、
「薬の問題を解いて合格する」学習アプリを表す。"""
from PIL import Image, ImageDraw, ImageFilter

S = 1024
TOP = (18, 140, 116)     # kBrand 寄りの明るいティール
BOTTOM = (10, 90, 74)    # kBrandDark

img = Image.new("RGB", (S, S), BOTTOM)
d = ImageDraw.Draw(img)
# 縦方向グラデーション背景
for y in range(S):
    t = y / S
    r = int(TOP[0] + (BOTTOM[0] - TOP[0]) * t)
    g = int(TOP[1] + (BOTTOM[1] - TOP[1]) * t)
    b = int(TOP[2] + (BOTTOM[2] - TOP[2]) * t)
    d.line([(0, y), (S, y)], fill=(r, g, b))


def capsule(length, thick, c_left, c_right):
    """二色のカプセル画像（RGBA）を作る。"""
    cap = Image.new("RGBA", (length, thick), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cap)
    cd.rectangle([0, 0, length // 2, thick], fill=c_left)
    cd.rectangle([length // 2, 0, length, thick], fill=c_right)
    mask = Image.new("L", (length, thick), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([0, 0, length - 1, thick - 1], radius=thick // 2,
                         fill=255)
    cap.putalpha(mask)
    # 中央の継ぎ目
    cd.line([(length // 2, 8), (length // 2, thick - 8)],
            fill=(20, 80, 70, 70), width=5)
    # 上側のうっすらした光沢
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


# 白＋淡いミントのカプセル（左上→右下に傾ける）
L, T = 620, 240
cap = capsule(L, T, (255, 255, 255, 255), (214, 240, 232, 255))
place(img, cap, -32, S * 0.46, S * 0.46)

# 金のチェックバッジ（右下＝正解・合格）
badge_d = ImageDraw.Draw(img)
bc = (S * 0.70, S * 0.70)
br = 150
# 影
shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(shadow).ellipse(
    [bc[0] - br + 8, bc[1] - br + 14, bc[0] + br + 8, bc[1] + br + 14],
    fill=(0, 0, 0, 90))
shadow = shadow.filter(ImageFilter.GaussianBlur(16))
img.paste(shadow, (0, 0), shadow)
# バッジ本体（金）
badge_d.ellipse([bc[0] - br, bc[1] - br, bc[0] + br, bc[1] + br],
                fill=(224, 163, 62))
badge_d.ellipse([bc[0] - br, bc[1] - br, bc[0] + br, bc[1] + br],
                outline=(255, 255, 255), width=14)
# チェックマーク（白・太線）
badge_d.line(
    [(bc[0] - 64, bc[1] + 6), (bc[0] - 14, bc[1] + 58), (bc[0] + 74, bc[1] - 56)],
    fill=(255, 255, 255), width=34, joint="curve")

img.save("assets/icon/icon.png")
print("wrote assets/icon/icon.png", img.size)
