#!/usr/bin/env python3
"""Compose App Store artwork from actual simulator captures."""

from pathlib import Path
from datetime import datetime
import hashlib
import json
import zipfile

from PIL import Image, ImageCms, ImageDraw, ImageFilter, ImageFont, ImageOps

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
OUT = HERE / "export"
REVIEW = HERE / "review"
SOURCES = HERE / "sources"
RED = "#AB3B3A"
WHITE = "#FFF4EF"
INK = "#25292A"
PAPER = "#F2F4F3"
SONGTI = "/System/Library/Fonts/Supplemental/Songti.ttc"
SANS = "/System/Library/Fonts/STHeiti Medium.ttc"
LATIN = "/System/Library/Fonts/Helvetica.ttc"
ICC = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB")).tobytes()
SAFE = {
    "01-header-3840x1646.png": (1097, 493, 2743, 1154),
    "02-search-3840x2560.png": (836, 765, 3004, 1795),
}
CHECKS = []


def font(size, serif=False, latin=False):
    path = LATIN if latin else SONGTI if serif else SANS
    return ImageFont.truetype(path, size, index=6 if serif else 0)


def text(image, xy, value, size, color, serif=False, latin=False, anchor="mm"):
    draw = ImageDraw.Draw(image)
    face = font(size, serif, latin)
    draw.text(xy, value, font=face, fill=color, anchor=anchor)
    return draw.textbbox(xy, value, font=face, anchor=anchor)


def mark(image, center, size, color):
    source = Image.open(
        ROOT / "ios/OraculoWidget/Assets.xcassets/WidgetMark.imageset/widget-mark@3x.png"
    ).convert("RGBA")
    alpha = source.getchannel("A")
    bbox = alpha.getbbox()
    alpha = ImageOps.contain(alpha.crop(bbox), (size, size), Image.Resampling.LANCZOS)
    image.paste(
        color,
        (round(center[0] - alpha.width / 2), round(center[1] - alpha.height / 2)),
        alpha,
    )


def save(image, name):
    image.convert("RGB").save(OUT / name, icc_profile=ICC, optimize=True)
    if name in SAFE:
        preview = image.copy()
        draw = ImageDraw.Draw(preview)
        draw.rectangle(SAFE[name], outline="#00DA8A", width=5)
        preview.resize((1280, round(preview.height / 3))).save(
            REVIEW / name.replace(".png", "-safe-area.jpg"), quality=92
        )
        box = SAFE[name]
        for label, rect in CHECKS:
            if label.startswith(name):
                assert (
                    box[0] <= rect[0]
                    and box[1] <= rect[1]
                    and rect[2] <= box[2]
                    and rect[3] <= box[3]
                ), (label, rect, box)


def phone(canvas, source_name, x, y, width, shadow=True):
    source = Image.open(SOURCES / source_name).convert("RGB")
    height = round(width * source.height / source.width)
    screen = source.resize((width, height), Image.Resampling.LANCZOS)
    short_edge = min(width, height)
    pad = round(short_edge * 0.018)
    frame_width, frame_height = width + pad * 2, height + pad * 2
    radius = round(short_edge * 0.15)
    frame = Image.new("RGBA", (frame_width, frame_height))
    draw = ImageDraw.Draw(frame)
    draw.rounded_rectangle(
        (0, 0, frame_width - 1, frame_height - 1),
        radius=radius + pad,
        fill="#121414",
        outline="#656969",
        width=max(2, pad // 4),
    )
    mask = Image.new("L", (width, height))
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, width - 1, height - 1), radius=radius, fill=255
    )
    frame.paste(screen, (pad, pad), mask)
    if shadow:
        shade = Image.new("RGBA", canvas.size)
        shade.paste(
            Image.new("RGBA", frame.size, (25, 30, 30, 40)),
            (x + pad, y + pad + 20),
            frame.getchannel("A"),
        )
        canvas.paste(
            Image.alpha_composite(canvas.convert("RGBA"), shade.filter(ImageFilter.GaussianBlur(24))),
            (0, 0),
        )
    canvas.paste(frame, (x, y), frame)
    return frame_width, frame_height


def header():
    name = "01-header-3840x1646.png"
    image = Image.new("RGB", (3840, 1646), RED)
    CHECKS.append(
        (name + "-phrase", text(image, (1920, 755), "好事将至", 252, WHITE, serif=True))
    )
    mark(image, (1814, 1010), 74, WHITE)
    CHECKS.append(
        (name + "-brand", text(image, (1984, 1008), "Oraculo", 60, WHITE, latin=True))
    )
    save(image, name)


def search():
    name = "02-search-3840x2560.png"
    image = Image.new("RGB", (3840, 2560), PAPER)
    CHECKS.append(
        (
            name + "-title",
            text(image, (1920, 933), "每日短句小组件", 110, INK),
        )
    )
    # Keep both real screen crops and their labels inside the art safe area.
    for source_name, x, label in [
        ("lock.png", 1030, "锁屏"),
        ("home.png", 2010, "主屏"),
    ]:
        CHECKS.append(
            (name + "-" + label, text(image, (x + 400, 1055), label, 46, INK))
        )
        source = Image.open(SOURCES / source_name).convert("RGB")
        crop = source.crop((0, 0, source.width, 850))
        resized = crop.resize((800, round(crop.height * 800 / crop.width)), Image.Resampling.LANCZOS)
        h = resized.height
        mask = Image.new("L", resized.size)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, 799, h - 1), radius=75, fill=255)
        image.paste(resized, (x, 1115), mask)
        CHECKS.append((name + "-" + source_name, (x, 1115, x + 800, 1115 + h)))
    save(image, name)


def screenshots():
    config = [
        ("lock.png", "03-lock-screen-1206x2622.png", "锁屏小组件", PAPER, INK),
        ("home.png", "04-home-screen-1206x2622.png", "主屏小组件", "#F1ECEB", INK),
        ("app-red.png", "05-change-phrase-1206x2622.png", "长按换一句", RED, WHITE),
    ]
    for source, output, caption, background, foreground in config:
        image = Image.new("RGB", (1206, 2622), background)
        text(image, (603, 202), caption, 86, foreground)
        text(image, (603, 340), "Oraculo", 32, foreground, latin=True)
        phone(image, source, 145, 520, 884)
        save(image, output)


def standby():
    source = Image.open(SOURCES / "standby.png").convert("RGB")
    assert source.size == (1206, 2622), source.size
    # simctl records the physical framebuffer; rotate it to match the visible UI.
    source = source.transpose(Image.Transpose.ROTATE_270)
    source.save(SOURCES / "standby-landscape.png", icc_profile=ICC, optimize=True)
    image = Image.new("RGB", (2622, 1206), PAPER)
    text(image, (1311, 115), "待机显示", 82, INK)
    text(image, (1311, 225), "Oraculo", 32, INK, latin=True)
    phone(image, "standby-landscape.png", 396, 295, 1800)
    save(image, "06-standby-2622x1206.png")


def contact_sheet():
    names = [p for p in sorted(OUT.glob("*.png")) if p.name[:2].isdigit()]
    sheet = Image.new("RGB", (1800, 2240), "#FFFFFF")
    positions = {
        "01": (40, 100, 1720, 738),
        "02": (40, 970, 680, 454),
        "03": (770, 970, 300, 652),
        "04": (1110, 970, 300, 652),
        "05": (1450, 970, 300, 652),
        "06": (400, 1730, 1000, 460),
    }
    for p in names:
        x, y, width, height = positions[p.name[:2]]
        asset = Image.open(p)
        asset.thumbnail((width, height), Image.Resampling.LANCZOS)
        sheet.paste(asset, (x, y))
        text(sheet, (x, y - 25), p.name, 20, "#61676A", latin=True, anchor="lb")
    sheet.save(REVIEW / "overview.jpg", quality=94, icc_profile=ICC)


def main():
    OUT.mkdir(exist_ok=True)
    REVIEW.mkdir(exist_ok=True)
    for name in ["lock.png", "home.png", "app-red.png", "standby.png"]:
        assert (SOURCES / name).exists(), f"Missing actual screen capture: {name}"
    header()
    search()
    screenshots()
    standby()
    contact_sheet()
    manifest = []
    expected = {
        "01-header-3840x1646.png": (3840, 1646),
        "02-search-3840x2560.png": (3840, 2560),
        "03-lock-screen-1206x2622.png": (1206, 2622),
        "04-home-screen-1206x2622.png": (1206, 2622),
        "05-change-phrase-1206x2622.png": (1206, 2622),
        "06-standby-2622x1206.png": (2622, 1206),
    }
    for p in sorted(OUT.glob("*.png")):
        image = Image.open(p)
        image.load()
        assert image.size == expected[p.name]
        assert image.mode == "RGB"
        assert "transparency" not in image.info
        assert image.info.get("icc_profile"), p.name
        manifest.append(
            {
                "file": p.name,
                "size": list(image.size),
                "mode": image.mode,
                "hasAlpha": "A" in image.getbands(),
                "sha256": hashlib.sha256(p.read_bytes()).hexdigest(),
            }
        )
    assert len(manifest) == 6
    (REVIEW / "validation.json").write_text(json.dumps(manifest, indent=2) + "\n")
    sources = []
    for name in ["app-red.png", "home.png", "lock.png", "standby.png"]:
        p = SOURCES / name
        sources.append(
            {
                "file": name,
                "modifiedAt": datetime.fromtimestamp(p.stat().st_mtime).astimezone().isoformat(),
                "size": list(Image.open(p).size),
                "sha256": hashlib.sha256(p.read_bytes()).hexdigest(),
                "method": "Native iPhone 17 Pro simulator screenshot, iOS 26.5.",
            }
        )
    (SOURCES / "captures.json").write_text(json.dumps(sources, indent=2) + "\n")
    with zipfile.ZipFile(
        HERE / "Oraculo-App-Store-assets-2026-12-02.zip", "w", zipfile.ZIP_DEFLATED
    ) as archive:
        for name in expected:
            archive.write(OUT / name, "export/" + name)
        for name in ["README.md", "copy.zh-Hans.md"]:
            archive.write(HERE / name, name)
        archive.write(SOURCES / "standby-landscape.png", "sources/standby-landscape.png")
    print(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    main()
