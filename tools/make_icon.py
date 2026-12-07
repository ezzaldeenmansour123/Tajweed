#!/usr/bin/env python3
"""Generate launcher icons from assets/app_icon.png (the owner's real
black-and-white logo, supplied 2026-11-30): legacy mipmaps plus an
adaptive icon (foreground = logo inside the safe zone, background =
cream). If the source file is absent (binary files are not committed
via the text-only snapshot push), generate a temporary B&W placeholder
— white square, dark-blue circle, white letter T — so CI still
produces a launcher icon. The placeholder is marked as such in
README.md / reports. Never present it as the final brand.
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "app_icon.png")
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
SIZES = {"mipmap-mdpi": 48, "mipmap-hdpi": 72, "mipmap-xhdpi": 96,
         "mipmap-xxhdpi": 144, "mipmap-xxxhdpi": 192}
BACKGROUND = (250, 246, 239, 255)  # cream, matches the app theme


def load_source():
    if not os.path.exists(SRC):
        from PIL import ImageDraw
        img = Image.new("RGBA", (512, 512), (255, 255, 255, 255))
        draw = ImageDraw.Draw(img)
        draw.ellipse([56, 56, 456, 456], fill=(22, 50, 79, 255))
        try:
            draw.text((256, 256), "T", fill=(255, 255, 255, 255),
                      anchor="mm", font_size=280)
        except TypeError:
            draw.text((256, 256), "T", fill=(255, 255, 255, 255), anchor="mm")
        print("make_icon: generated temporary placeholder icon (no source file)")
        return img
    return Image.open(SRC).convert("RGBA")


def main():
    img = load_source()
    # Legacy mipmaps (pre-adaptive-icon launchers).
    for folder, size in SIZES.items():
        d = os.path.join(RES, folder)
        os.makedirs(d, exist_ok=True)
        img.resize((size, size), Image.LANCZOS).save(
            os.path.join(d, "ic_launcher.png"))
        print(f"wrote {folder}/ic_launcher.png {size}px")
    # Adaptive icon: 432px foreground canvas, logo scaled into the
    # 264px safe zone centred, cream background colour resource.
    fg_dir = os.path.join(RES, "drawable-xxxhdpi")
    os.makedirs(fg_dir, exist_ok=True)
    canvas = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    logo = img.copy()
    logo.thumbnail((264, 264), Image.LANCZOS)
    canvas.paste(logo, ((432 - logo.width) // 2, (432 - logo.height) // 2), logo)
    canvas.save(os.path.join(fg_dir, "ic_launcher_foreground.png"))
    print("wrote drawable-xxxhdpi/ic_launcher_foreground.png 432px")
    values = os.path.join(RES, "values")
    os.makedirs(values, exist_ok=True)
    with open(os.path.join(values, "ic_launcher_background.xml"), "w",
              encoding="utf-8") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
                '    <color name="ic_launcher_background">#FAF6EF</color>\n'
                '</resources>\n')
    anydpi = os.path.join(RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w",
              encoding="utf-8") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n'
                '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                '    <background android:drawable="@color/ic_launcher_background"/>\n'
                '    <foreground android:drawable="@drawable/ic_launcher_foreground"/>\n'
                '</adaptive-icon>\n')
    print("wrote adaptive icon (mipmap-anydpi-v26/ic_launcher.xml)")


if __name__ == "__main__":
    main()
