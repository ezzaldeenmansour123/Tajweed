#!/usr/bin/env python3
"""Resize assets/app_icon.png (the owner's real black-and-white logo,
supplied 2026-11-30) into the Android mipmap densities. If the source file
is absent (binary files are not committed via the text-only snapshot push),
generate a temporary B&W placeholder — white square, dark-blue circle,
white letter T — so CI still produces a launcher icon. The placeholder is
text-only and is marked as such in README.md / PHASE1_REPORT.md. Never
present it as the final brand.
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "app_icon.png")
SIZES = {"mipmap-mdpi": 48, "mipmap-hdpi": 72, "mipmap-xhdpi": 96,
         "mipmap-xxhdpi": 144, "mipmap-xxxhdpi": 192}

def main():
    if not os.path.exists(SRC):
        # No icon source in the repo (binary files are not committed via the
        # text-only snapshot push): generate a temporary B&W placeholder —
        # white square, dark-blue circle, white letter T — so CI still
        # produces a launcher icon. The real logo replaces this later.
        from PIL import ImageDraw
        img = Image.new("RGBA", (512, 512), (255, 255, 255, 255))
        draw = ImageDraw.Draw(img)
        draw.ellipse([56, 56, 456, 456], fill=(22, 50, 79, 255))
        try:
            draw.text((256, 256), "T", fill=(255, 255, 255, 255),
                      anchor="mm", font_size=280)
        except TypeError:  # old Pillow without font_size
            draw.text((256, 256), "T", fill=(255, 255, 255, 255), anchor="mm")
        print("make_icon: generated temporary placeholder icon (no source file)")
    else:
        img = Image.open(SRC).convert("RGBA")
    for folder, size in SIZES.items():
        d = os.path.join(ROOT, "android", "app", "src", "main", "res", folder)
        os.makedirs(d, exist_ok=True)
        img.resize((size, size), Image.LANCZOS).save(
            os.path.join(d, "ic_launcher.png"))
        print(f"wrote {folder}/ic_launcher.png {size}px")


if __name__ == "__main__":
    main()
