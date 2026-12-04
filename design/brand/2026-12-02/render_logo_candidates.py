#!/usr/bin/env python3
"""Render review-only Oraculo marks from shared vector geometry."""

from __future__ import annotations

import hashlib
import json
import math
import shutil
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

import numpy as np
from matplotlib.backends.backend_agg import FigureCanvasAgg
from matplotlib.figure import Figure
from matplotlib.patches import PathPatch
from matplotlib.path import Path as VectorPath
from PIL import Image, ImageCms, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
EXPORT = HERE / "export"
REVIEW = HERE / "review"
SELECTED = HERE / "selected-a"
SANS = "/System/Library/Fonts/STHeiti Medium.ttc"
LATIN = "/System/Library/Fonts/Helvetica.ttc"
INK = "#242828"
LIGHT = "#FAFAF8"
ICC = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB")).tobytes()
ORIGINAL_ICON = ROOT / "ios/Oraculo/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
ORIGINAL_MARK = (
    ROOT
    / "ios/OraculoWidget/Assets.xcassets/WidgetMark.imageset/widget-mark@3x.png"
)
PALETTES = [
    ("浅色", "#F4F5F2", INK),
    ("深色", "#242828", LIGHT),
    ("蓝色", "#416B8A", LIGHT),
    ("绿色", "#3F6A57", LIGHT),
    ("黄色", "#E7C760", INK),
    ("红色", "#AB3B3A", LIGHT),
]


def face(size: int, latin: bool = False) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(LATIN if latin else SANS, size)


def text(
    image: Image.Image,
    xy: tuple[int, int],
    content: str,
    size: int = 24,
    color: str = INK,
    *,
    anchor: str = "la",
    latin: bool = False,
) -> None:
    ImageDraw.Draw(image).text(
        xy, content, font=face(size, latin), fill=color, anchor=anchor
    )


def smooth_width(t: np.ndarray, keys: list[tuple[float, float]]) -> np.ndarray:
    result = np.empty_like(t)
    for (start, width_a), (end, width_b) in zip(keys, keys[1:]):
        selected = (t >= start) & (t <= end)
        unit = (t[selected] - start) / (end - start)
        eased = unit * unit * (3 - 2 * unit)
        result[selected] = width_a + (width_b - width_a) * eased
    return result


def outline(variant: str, compact: bool = False) -> np.ndarray:
    t = np.linspace(0, 1, 181)
    if variant == "a":
        turns = 558 if compact else 584
        angle = np.deg2rad(824 - turns + turns * t)
        radius = 29 + 302 * t**1.04
        x = radius * np.cos(angle) * (1 + 0.035 * np.sin(math.pi * t))
        y = radius * np.sin(angle) * 1.045
        widths = smooth_width(
            t,
            [
                (0, 39 if compact else 34),
                (0.20, 47 if compact else 43),
                (0.57, 76),
                (0.80, 66),
                (1, 28),
            ],
        )
    else:
        turns = 535 if compact else 558
        angle = np.deg2rad(831 - turns + turns * t)
        radius = 32 + 296 * t
        x, y = radius * np.cos(angle), radius * np.sin(angle)
        widths = smooth_width(
            t,
            [
                (0, 44 if compact else 39),
                (0.20, 53),
                (0.76, 58),
                (1, 44),
            ],
        )

    centerline = np.column_stack([x, y])
    tangents = np.gradient(centerline, axis=0)
    tangents /= np.linalg.norm(tangents, axis=1)[:, None]
    normals = np.column_stack([-tangents[:, 1], tangents[:, 0]])
    left = centerline + normals * widths[:, None] / 2
    right = centerline - normals * widths[:, None] / 2
    end_angle = math.atan2(normals[-1, 1], normals[-1, 0])
    end_angles = np.linspace(end_angle, end_angle - math.pi, 15)
    end_cap = centerline[-1] + widths[-1] / 2 * np.column_stack(
        [np.cos(end_angles), np.sin(end_angles)]
    )
    start_angle = math.atan2(-normals[0, 1], -normals[0, 0])
    start_angles = np.linspace(start_angle, start_angle - math.pi, 15)
    start_cap = centerline[0] + widths[0] / 2 * np.column_stack(
        [np.cos(start_angles), np.sin(start_angles)]
    )
    points = np.concatenate([left, end_cap[1:-1], right[::-1], start_cap[1:-1]])
    minimum, maximum = points.min(axis=0), points.max(axis=0)
    points -= (minimum + maximum) / 2
    points *= 800 / max(maximum - minimum)
    points += 500
    return points


def vector_path(points: np.ndarray) -> VectorPath:
    vertices = [points[0]]
    codes = [VectorPath.MOVETO]
    count = len(points)
    for index in range(count):
        previous = points[(index - 1) % count]
        start = points[index]
        end = points[(index + 1) % count]
        following = points[(index + 2) % count]
        vertices.extend(
            [
                start + (end - previous) / 6,
                end - (following - start) / 6,
                end,
            ]
        )
        codes.extend([VectorPath.CURVE4] * 3)
    vertices.append(points[0])
    codes.append(VectorPath.CLOSEPOLY)
    return VectorPath(vertices, codes)


def svg_data(path: VectorPath) -> str:
    parts = []
    index = 0
    while index < len(path.codes):
        code = path.codes[index]
        if code == VectorPath.MOVETO:
            point = path.vertices[index]
            parts.append(f"M{point[0]:.3f},{point[1]:.3f}")
            index += 1
        elif code == VectorPath.CURVE4:
            controls = path.vertices[index : index + 3]
            parts.append(
                "C" + " ".join(f"{x:.3f},{y:.3f}" for x, y in controls)
            )
            index += 3
        else:
            parts.append("Z")
            index += 1
    return " ".join(parts)


def save_svg(path: VectorPath, destination: Path, color: str = INK) -> None:
    destination.write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000"'
        ' role="img" aria-label="Oraculo">\n'
        f'  <path fill="{color}" d="{svg_data(path)}"/>\n'
        "</svg>\n",
        encoding="utf-8",
    )


def render_mark(path: VectorPath, size: int, color: str = INK) -> Image.Image:
    # Render above the target resolution so the 16 px review is representative.
    render_size = max(256, size * 2)
    figure = Figure(figsize=(render_size / 100, render_size / 100), dpi=100)
    figure.patch.set_alpha(0)
    canvas = FigureCanvasAgg(figure)
    axes = figure.add_axes((0, 0, 1, 1))
    axes.set_xlim(0, 1000)
    axes.set_ylim(1000, 0)
    axes.set_axis_off()
    axes.add_patch(PathPatch(path, facecolor=color, edgecolor="none"))
    canvas.draw()
    image = Image.fromarray(np.asarray(canvas.buffer_rgba()).copy())
    return image.resize((size, size), Image.Resampling.LANCZOS)


def save_png(image: Image.Image, destination: Path) -> None:
    image.save(destination, icc_profile=ICC, optimize=True)


def app_icon(path: VectorPath, dark: bool = True) -> Image.Image:
    image = Image.new("RGB", (1024, 1024), INK if dark else "#F3F4F1")
    mark = render_mark(path, 850, LIGHT if dark else INK)
    image.paste(mark, (87, 87), mark)
    return image


def paste_icon(image: Image.Image, icon: Image.Image, x: int, y: int, size: int):
    resized = icon.resize((size, size), Image.Resampling.LANCZOS)
    mask = Image.new("L", (size * 3, size * 3))
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size * 3 - 1, size * 3 - 1), radius=size * 0.67, fill=255
    )
    mask = mask.resize((size, size), Image.Resampling.LANCZOS)
    image.paste(resized, (x, y), mask)


def place_mark(
    image: Image.Image,
    path: VectorPath,
    x: int,
    y: int,
    size: int,
    color: str = INK,
) -> None:
    mark = render_mark(path, size, color)
    image.paste(mark, (x, y), mark)


def review_comparison(paths: dict[str, VectorPath]) -> None:
    image = Image.new("RGB", (1800, 1540), "#FFFFFF")
    draw = ImageDraw.Draw(image)
    text(image, (64, 48), "Oraculo", 43, latin=True)
    text(image, (64, 110), "标志精修 · 先看形状，再看颜色", 25, "#626969")
    columns = [(64, "现版", None), (640, "A · 柔线", "a"), (1216, "B · 匀线", "b")]
    original = Image.open(ORIGINAL_ICON).convert("RGB")
    for x, title, variant in columns:
        text(image, (x, 198), title, 30)
        text(
            image,
            (x, 246),
            "多层投影"
            if variant is None
            else "保留粗细变化，收细末端"
            if variant == "a"
            else "线条均匀，形状更规整",
            22,
            "#626969",
        )
        if variant is None:
            paste_icon(image, original, x + 116, 306, 264)
        else:
            place_mark(image, paths[variant], x + 102, 290, 296)
        text(image, (x, 634), "图标 · 深 / 浅", 22, "#626969")
        if variant is None:
            paste_icon(image, original, x + 62, 690, 134)
            # The existing light mark has no dark counterpart; show only the real icon.
            text(image, (x + 278, 742), "—", 28, "#9A9F9F")
        else:
            paste_icon(image, app_icon(paths[variant]), x + 62, 690, 134)
            paste_icon(image, app_icon(paths[variant], False), x + 278, 690, 134)
        text(image, (x, 878), "实际尺寸 · 60 / 40 / 24 / 16 px", 22, "#626969")
        for offset, size in zip([68, 190, 304, 414], [60, 40, 24, 16]):
            if variant is None:
                paste_icon(image, original, x + offset, 950 + (60 - size) // 2, size)
            else:
                paste_icon(
                    image,
                    app_icon(paths[variant]),
                    x + offset,
                    950 + (60 - size) // 2,
                    size,
                )
        if variant is not None:
            text(image, (x, 1080), "单色适配", 22, "#626969")
            for index, (_, background, foreground) in enumerate(PALETTES):
                sx = x + (index % 3) * 166
                sy = 1142 + (index // 3) * 154
                draw.rectangle((sx, sy, sx + 150, sy + 138), fill=background)
                place_mark(image, paths[variant], sx + 28, sy + 22, 94, foreground)
        else:
            text(image, (x, 1100), "对照沿用当前实际资源。", 22, "#626969")
            text(image, (x, 1140), "A / B 均为候选，尚未替换产品资源。", 22, "#626969")
    save_png(image, REVIEW / "01-comparison.png")


def review_adaptability(paths: dict[str, VectorPath]) -> None:
    image = Image.new("RGB", (1800, 1320), "#FFFFFF")
    draw = ImageDraw.Draw(image)
    text(image, (64, 48), "颜色适配与锁屏尺寸", 37)
    text(image, (64, 108), "同一个单色标志，随背景切换深色或浅色", 24, "#626969")
    for row, (variant, title) in enumerate([("a", "A · 柔线"), ("b", "B · 匀线")]):
        top = 190 + row * 548
        text(image, (64, top), title, 29)
        for column, (name, background, foreground) in enumerate(PALETTES):
            x, y = 64 + column * 284, top + 65
            draw.rectangle((x, y, x + 252, y + 224), fill=background)
            place_mark(image, paths[variant], x + 36, y + 12, 180, foreground)
            text(image, (x + 126, y + 202), name, 19, foreground, anchor="mm")
        text(image, (64, top + 336), "锁屏光学校正版", 23, "#626969")
        small = vector_path(outline(variant, compact=True))
        for column, size in enumerate([40, 24, 20, 16]):
            x = 430 + column * 194
            y = top + 320
            draw.rectangle((x - 28, y - 12, x + 100, y + 78), fill=INK)
            place_mark(image, small, x + 36 - size // 2, y + 32 - size // 2, size, LIGHT)
            text(image, (x + 36, y + 108), f"{size} px", 19, "#626969", anchor="mm")
        place_mark(image, paths[variant], 1300, top + 317, 70)
        text(image, (1380, top + 352), "Oraculo", 41, anchor="lm", latin=True)
    save_png(image, REVIEW / "02-adaptability.png")


def review_context(paths: dict[str, VectorPath]) -> None:
    image = Image.new("RGB", (1800, 1140), "#FFFFFF")
    draw = ImageDraw.Draw(image)
    text(image, (64, 48), "界面中的使用比例", 37)
    text(image, (64, 110), "示意排版，用于比较标志，不代表产品界面变更", 23, "#626969")
    for column, (variant, title) in enumerate([("a", "A · 柔线"), ("b", "B · 匀线")]):
        x = 64 + column * 880
        text(image, (x, 198), title, 30)
        for index, (background, foreground, phrase) in enumerate(
            [
                ("#416B8A", LIGHT, "好事将至"),
                ("#E7C760", INK, "苹果分你一半"),
                ("#F3F4F1", INK, "follow your heart"),
            ]
        ):
            y = 260 + index * 250
            draw.rectangle((x, y, x + 792, y + 208), fill=background)
            place_mark(image, paths[variant], x + 28, y + 50, 96, foreground)
            text(
                image,
                (x + 150, y + 92),
                phrase,
                40 if index < 2 else 34,
                foreground,
                anchor="lm",
                latin=index == 2,
            )
            text(
                image,
                (x + 150, y + 150),
                "Oraculo",
                22,
                foreground,
                anchor="lm",
                latin=True,
            )
    save_png(image, REVIEW / "03-context.png")


def review_selected_a(path: VectorPath) -> None:
    image = Image.new("RGB", (1600, 1250), "#FFFFFF")
    draw = ImageDraw.Draw(image)
    text(image, (64, 48), "Oraculo", 43, latin=True)
    text(image, (1536, 58), "A · 柔线", 27, anchor="ra")
    text(image, (64, 112), "螺旋标志 · 标准版与小尺寸版", 24, "#626969")

    place_mark(image, path, 104, 170, 462)
    place_mark(image, path, 200, 618, 66)
    text(image, (278, 651), "Oraculo", 43, anchor="lm", latin=True)
    text(image, (814, 205), "App 图标预览", 25)
    for x, dark, label in [(814, True, "深色"), (1150, False, "浅色")]:
        paste_icon(image, app_icon(path, dark), x, 266, 208)
        text(image, (x + 104, 516), label, 23, anchor="mm")
    text(image, (814, 568), "底色可随使用场景调整", 23, "#626969")

    text(image, (64, 706), "背景适配", 28)
    for index, (name, background, foreground) in enumerate(PALETTES):
        x, y = 64 + index * 249, 762
        draw.rectangle((x, y, x + 226, y + 190), fill=background)
        place_mark(image, path, x + 43, y + 5, 140, foreground)
        text(image, (x + 113, y + 166), name, 20, foreground, anchor="mm")

    text(image, (64, 1026), "锁屏小尺寸", 28)
    text(image, (64, 1074), "按实际像素展示", 22, "#626969")
    small = vector_path(outline("a", compact=True))
    for index, size in enumerate([40, 24, 20, 16]):
        x, y = 480 + index * 268, 1032
        draw.rectangle((x, y, x + 220, y + 100), fill=INK)
        place_mark(
            image,
            small,
            x + 110 - size // 2,
            y + 50 - size // 2,
            size,
            LIGHT,
        )
        text(image, (x + 110, y + 136), f"{size} px", 20, "#626969", anchor="mm")
    save_png(image, REVIEW / "04-selected-a.png")


def asset_records(folder: Path) -> list[dict]:
    records = []
    for path in sorted(folder.rglob("*")):
        if path.suffix not in {".png", ".svg"}:
            continue
        record = {
            "file": str(path.relative_to(folder)),
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        }
        if path.suffix == ".svg":
            document = ET.parse(path).getroot()
            assert document.attrib["viewBox"] == "0 0 1000 1000"
            shapes = document.findall("{http://www.w3.org/2000/svg}path")
            assert len(shapes) == 1
            assert shapes[0].attrib["d"].endswith("Z")
        else:
            with Image.open(path) as image:
                image.load()
                assert image.info.get("icc_profile") == ICC
                record["size"] = list(image.size)
                record["mode"] = image.mode
                if path.name.startswith("app-icon"):
                    assert image.size == (1024, 1024)
                    assert image.mode == "RGB"
                else:
                    expected_size = (
                        24 * int(path.stem.split("@")[1][0])
                        if "@" in path.stem
                        else 1024
                    )
                    assert image.size == (expected_size, expected_size)
                    assert image.mode == "RGBA"
                    bounds = (
                        image.getchannel("A")
                        .point(lambda value: 255 if value > 127 else 0)
                        .getbbox()
                    )
                    assert bounds
                    assert all(edge > 0 for edge in bounds[:2])
                    assert bounds[2] < image.width and bounds[3] < image.height
                    record["visibleBounds"] = list(bounds)
        records.append(record)
    return records


def package_selected_a(original_hashes: dict[str, str]) -> int:
    assets = SELECTED / "assets"
    assets.mkdir(parents=True, exist_ok=True)
    for source in sorted((EXPORT / "a").iterdir()):
        destination = assets / source.name
        shutil.copyfile(source, destination)
        assert source.read_bytes() == destination.read_bytes()
    small = vector_path(outline("a", compact=True))
    for name, color in [("dark", INK), ("light", LIGHT)]:
        save_svg(small, assets / f"mark-small-{name}.svg", color)
    shutil.copyfile(REVIEW / "04-selected-a.png", SELECTED / "preview.png")
    records = asset_records(assets)
    assert len(records) == 16
    (SELECTED / "validation.json").write_text(
        json.dumps(
            {
                "status": "selected-shape-local-assets",
                "selectedVariant": "a",
                "geometryMatchesCandidateA": True,
                "iconBackground": "preview-only",
                "productionAssetsUnchanged": original_hashes,
                "files": records,
            },
            ensure_ascii=False,
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    with zipfile.ZipFile(
        HERE / "Oraculo-logo-A-2026-12-02.zip",
        "w",
        compression=zipfile.ZIP_DEFLATED,
    ) as archive:
        for path in sorted(SELECTED.rglob("*")):
            if path.is_file():
                archive.write(path, str(path.relative_to(SELECTED)))
        assert archive.testzip() is None
    return len(records)


def main() -> None:
    EXPORT.mkdir(parents=True, exist_ok=True)
    REVIEW.mkdir(parents=True, exist_ok=True)
    original_hashes = {
        str(path.relative_to(ROOT)): hashlib.sha256(path.read_bytes()).hexdigest()
        for path in [ORIGINAL_ICON, ORIGINAL_MARK]
    }
    paths = {}
    for variant in ["a", "b"]:
        folder = EXPORT / variant
        folder.mkdir(exist_ok=True)
        path = vector_path(outline(variant))
        small = vector_path(outline(variant, compact=True))
        paths[variant] = path
        save_svg(path, folder / "mark.svg")
        save_svg(small, folder / "mark-small.svg")
        for color_name, color in [("dark", INK), ("light", LIGHT)]:
            save_svg(path, folder / f"mark-{color_name}.svg", color)
            save_png(
                render_mark(path, 1024, color),
                folder / f"mark-{color_name}-1024.png",
            )
            for scale in [1, 2, 3]:
                save_png(
                    render_mark(small, 24 * scale, color),
                    folder / f"mark-small-{color_name}@{scale}x.png",
                )
        for dark in [True, False]:
            save_png(
                app_icon(path, dark),
                folder / f"app-icon-{'dark' if dark else 'light'}-1024.png",
            )
    review_comparison(paths)
    review_adaptability(paths)
    review_context(paths)
    review_selected_a(paths["a"])
    manifest = asset_records(EXPORT)
    for record in manifest:
        record["file"] = "export/" + record["file"]
    for relative, digest in original_hashes.items():
        assert hashlib.sha256((ROOT / relative).read_bytes()).hexdigest() == digest
    report = {
        "status": "review-candidates",
        "productionAssetsUnchanged": original_hashes,
        "files": manifest,
    }
    (REVIEW / "validation.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    selected_count = package_selected_a(original_hashes)
    with zipfile.ZipFile(
        HERE / "Oraculo-logo-candidates-2026-12-02.zip",
        "w",
        compression=zipfile.ZIP_DEFLATED,
    ) as archive:
        for path in sorted(EXPORT.rglob("*")) + sorted(REVIEW.glob("*")):
            if path.is_file():
                archive.write(path, str(path.relative_to(HERE)))
        archive.write(HERE / "README.md", "README.md")
        archive.write(Path(__file__), Path(__file__).name)
    print(
        json.dumps(
            {
                "variants": list(paths),
                "exportCount": len(manifest),
                "selectedVariant": "a",
                "selectedExportCount": selected_count,
                "productionAssetsUnchanged": True,
                "review": str(REVIEW / "04-selected-a.png"),
                "selectedPackage": str(HERE / "Oraculo-logo-A-2026-12-02.zip"),
            },
            ensure_ascii=False,
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
