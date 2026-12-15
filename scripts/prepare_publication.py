#!/usr/bin/env python3
"""Prepare TubePod branding assets and app icon metadata for a review build."""
from pathlib import Path
import plistlib
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from psd_tools import PSDImage

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/brand/TubePod-icon-source.png"
RESOURCES = ROOT / "Resources"
BRAND = ROOT / "assets/brand"


def save_icon(source: Image.Image, name: str, size: int, target: Path) -> None:
    icon = source.resize((size, size), Image.Resampling.LANCZOS)
    icon.save(target / name, format="PNG", optimize=True)


def gradient_background(size: tuple[int, int]) -> Image.Image:
    width, height = size
    base = Image.new("RGB", size)
    pixels = base.load()
    for y in range(height):
        for x in range(width):
            dx = (x - width * 0.48) / width
            dy = (y - height * 0.38) / height
            glow = max(0.0, 1.0 - (dx * dx + dy * dy) ** 0.5 * 2.1)
            edge = y / max(1, height - 1)
            pixels[x, y] = (
                int(14 + 17 * glow + 4 * edge),
                int(13 + 9 * glow + 2 * edge),
                int(23 + 37 * glow + 12 * edge),
            )
    return base.convert("RGBA")


def build_layered_psd(icon: Image.Image) -> None:
    width, height = 1200, 1420
    base = gradient_background((width, height))
    glow = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow)
    glow_draw.ellipse((110, 30, 1090, 1010), fill=(103, 50, 255, 66))
    glow = glow.filter(ImageFilter.GaussianBlur(130))

    icon_layer = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    art = icon.convert("RGBA").resize((860, 860), Image.Resampling.LANCZOS)
    icon_layer.alpha_composite(art, ((width - 860) // 2, 80))

    text_layer = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(text_layer)
    bold_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    regular_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
    title_font = ImageFont.truetype(bold_path, 100)
    subtitle_font = ImageFont.truetype(regular_path, 25)
    title = "TubePod"
    title_box = draw.textbbox((0, 0), title, font=title_font)
    draw.text(((width - (title_box[2] - title_box[0])) / 2, 1010), title, font=title_font, fill=(255, 255, 255, 255))
    subtitle = "PLAYER INDEPENDENTE  •  iPOD TOUCH 5"
    sub_box = draw.textbbox((0, 0), subtitle, font=subtitle_font)
    draw.text(((width - (sub_box[2] - sub_box[0])) / 2, 1130), subtitle, font=subtitle_font, fill=(191, 184, 218, 255))

    psd = PSDImage.new("RGB", (width, height), color=(14, 13, 23), depth=8)
    psd.create_pixel_layer(base, name="01 · Fundo grafite editável")
    psd.create_pixel_layer(glow, name="02 · Brilho violeta (editável)")
    psd.create_pixel_layer(icon_layer, name="03 · Símbolo TubePod (arte original)")
    psd.create_pixel_layer(text_layer, name="04 · Wordmark e assinatura (camada raster)")
    psd.save(BRAND / "TubePod-brand-master.psd")


def main() -> None:
    if not SOURCE.is_file():
        raise SystemExit(f"Ícone-fonte não encontrado: {SOURCE}")
    icon = Image.open(SOURCE).convert("RGB")
    BRAND.mkdir(parents=True, exist_ok=True)
    RESOURCES.mkdir(parents=True, exist_ok=True)

    # Preserve the generated master and export legacy iOS icon sizes without pre-rounding corners.
    save_icon(icon, "TubePodIcon-57.png", 57, RESOURCES)
    save_icon(icon, "TubePodIcon-114.png", 114, RESOURCES)
    save_icon(icon, "TubePodIcon-60.png", 60, RESOURCES)
    save_icon(icon, "TubePodIcon-120.png", 120, RESOURCES)
    save_icon(icon, "CydiaIcon.png", 64, BRAND)
    save_icon(icon, "CydiaIcon.png", 64, ROOT)

    plist_path = RESOURCES / "Info.plist"
    info = plistlib.loads(plist_path.read_bytes())
    icon_files = ["TubePodIcon-120", "TubePodIcon-60", "TubePodIcon-114", "TubePodIcon-57"]
    info["CFBundleIconFiles"] = icon_files
    info["CFBundleIcons"] = {
        "CFBundlePrimaryIcon": {
            "CFBundleIconFiles": icon_files,
            "UIPrerenderedIcon": False,
        }
    }
    plist_path.write_bytes(plistlib.dumps(info, fmt=plistlib.FMT_XML, sort_keys=False))

    build_layered_psd(icon)
    icon.resize((1024, 1024), Image.Resampling.LANCZOS).save(BRAND / "TubePod-icon.png", format="PNG", optimize=True)
    print("OK: ícones iOS/Cydia, Info.plist e PSD em camadas gerados.")


if __name__ == "__main__":
    main()
