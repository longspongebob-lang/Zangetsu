#!/usr/bin/env python3
"""Generate StreamX legacy launcher mipmaps and Android TV banner PNGs."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RES_DIR = ROOT / "android" / "app" / "src" / "main" / "res"

OLED_BLACK = (0, 0, 0, 255)
PURE_WHITE = (255, 255, 255, 255)
CRIMSON = (229, 9, 20, 255)

MIPMAP_SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

FONT_CANDIDATES = (
    "/system/fonts/Roboto-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "/Library/Fonts/Arial Bold.ttf",
)


def _load_bold_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for candidate in FONT_CANDIDATES:
        if Path(candidate).is_file():
            return ImageFont.truetype(candidate, size=size)
    return ImageFont.load_default(size=size)


def _draw_streamx_mark(
    draw: ImageDraw.ImageDraw,
    origin_x: float,
    origin_y: float,
    scale: float,
) -> None:
    """Draw the geometric interlocking X + crimson play-triangle in a 108-unit box."""

    def pts(coords: list[tuple[float, float]]) -> list[tuple[float, float]]:
        return [(origin_x + x * scale, origin_y + y * scale) for x, y in coords]

    # Back slash (\)
    draw.polygon(pts([(27, 28), (38, 28), (80, 80), (69, 80)]), fill=PURE_WHITE)
    # Interlock knockout diamond
    draw.polygon(pts([(48, 54), (54, 47), (60, 54), (54, 61)]), fill=OLED_BLACK)
    # Forward slash (/)
    draw.polygon(pts([(27, 80), (38, 80), (80, 28), (69, 28)]), fill=PURE_WHITE)
    # Crimson play-triangle tucked into the right notch
    draw.polygon(pts([(66, 44), (84, 54), (66, 64)]), fill=CRIMSON)


def generate_launcher_icons() -> None:
    """Generate supersampled legacy ic_launcher.png across all Android densities."""
    for folder, size in MIPMAP_SIZES.items():
        ss = size * 4
        img = Image.new("RGBA", (ss, ss), OLED_BLACK)
        draw = ImageDraw.Draw(img)
        _draw_streamx_mark(draw, origin_x=0.0, origin_y=0.0, scale=ss / 108.0)
        out = img.resize((size, size), Image.Resampling.LANCZOS)
        out_path = RES_DIR / folder / "ic_launcher.png"
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out.save(out_path, format="PNG", optimize=True)


def generate_tv_banner() -> None:
    """Generate crisp 320x180 Android TV banner inside the TV safe zone."""
    width, height = 320, 180
    ss_w, ss_h = width * 4, height * 4  # 1280x720 supersampled canvas
    img = Image.new("RGBA", (ss_w, ss_h), OLED_BLACK)
    draw = ImageDraw.Draw(img)

    # Mark on the left-center inside TV safe zone (centered vertically)
    mark_box = 360.0
    mark_scale = mark_box / 108.0
    mark_x = 120.0
    mark_y = (ss_h - mark_box) / 2.0
    _draw_streamx_mark(draw, origin_x=mark_x, origin_y=mark_y, scale=mark_scale)

    # Crisp geometric bold "StreamX" typography on the right
    font = _load_bold_font(size=148)
    text_x = 490.0
    bbox = draw.textbbox((0, 0), "StreamX", font=font)
    text_h = bbox[3] - bbox[1]
    text_y = (ss_h - text_h) / 2.0 - bbox[1]

    draw.text((text_x, text_y), "Stream", font=font, fill=PURE_WHITE)
    stream_w = draw.textlength("Stream", font=font)
    draw.text((text_x + stream_w, text_y), "X", font=font, fill=CRIMSON)

    out = img.resize((width, height), Image.Resampling.LANCZOS)
    out_path = RES_DIR / "drawable-xhdpi" / "tv_banner.png"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out.save(out_path, format="PNG", optimize=True)


def main() -> None:
    generate_launcher_icons()
    generate_tv_banner()
    print("Generated StreamX launcher mipmaps and drawable-xhdpi/tv_banner.png")


if __name__ == "__main__":
    main()
