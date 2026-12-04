#!/usr/bin/env python3
"""Export the selected A mark to the app and widget asset catalogs."""

from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import xml.etree.ElementTree as ET
from pathlib import Path

from matplotlib.transforms import Affine2D
from PIL import Image, ImageChops


ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / "design/brand/2026-12-02"
CATALOGS = [
    ROOT / "ios/Oraculo/Assets.xcassets",
    ROOT / "ios/OraculoWidget/Assets.xcassets",
]
CHARGE_HASHES = {
    "charge-mark.png": "b61a100e6ed6912f212ed2a1c8a5d393b46014c77a98d4892b77681db3e2cc30",
    "charge-mark@2x.png": "3682c14ebf0ff7e93593e4ab60c80e464bba5297184f083ab0a0f72126bd732b",
    "charge-mark@3x.png": "24eded32a521936ef5389f4d7bc9e620a1a04f30ec40477c0aaf73134f46bd15",
}


def load_renderer():
    spec = importlib.util.spec_from_file_location(
        "oraculo_brand_renderer", BRAND / "render_logo_candidates.py"
    )
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def selected_path(renderer, *, small=False):
    path = renderer.vector_path(renderer.outline("a", compact=small))
    name = "mark-small.svg" if small else "mark.svg"
    document = ET.parse(BRAND / "selected-a/assets" / name).getroot()
    shape = document.find("{http://www.w3.org/2000/svg}path")
    assert shape is not None
    assert shape.attrib["d"] == renderer.svg_data(path), "Selected A geometry changed"
    return path


def images(renderer) -> dict[Path, Image.Image]:
    standard = selected_path(renderer)
    small = selected_path(renderer, small=True)
    # The system Label aligns the phrase; a 1.1pt optical inset centers the mark.
    inline = small.transformed(Affine2D().translate(0, 50))
    assert 0 < inline.get_extents().y0 < inline.get_extents().y1 < 1000
    result = {}
    icon_folder = CATALOGS[0] / "AppIcon.appiconset"
    result[icon_folder / "AppIcon.png"] = renderer.app_icon(standard, dark=False)
    # The system supplies the dark icon background.
    dark_icon = Image.new("RGBA", (1024, 1024))
    dark_icon.alpha_composite(
        renderer.render_mark(standard, 850, renderer.LIGHT), (87, 87)
    )
    result[icon_folder / "AppIcon-dark.png"] = dark_icon
    tinted_icon = Image.new("RGB", (1024, 1024), "#000000")
    tinted_mark = renderer.render_mark(standard, 850, "#FFFFFF")
    tinted_icon.paste(tinted_mark, (87, 87), tinted_mark)
    result[icon_folder / "AppIcon-tinted.png"] = tinted_icon
    for catalog in CATALOGS:
        for folder, stem, points, path in [
            ("WidgetMark", "widget-mark", 128, standard),
            ("WidgetMarkSmall", "widget-mark-small", 40, small),
            ("WidgetMarkInline", "widget-mark-inline", 22, inline),
        ]:
            for scale in [1, 2, 3]:
                suffix = "" if scale == 1 else f"@{scale}x"
                destination = catalog / f"{folder}.imageset" / f"{stem}{suffix}.png"
                result[destination] = renderer.render_mark(
                    path, points * scale, "#FFFFFF"
                )
    result[ROOT / "public/assets/app-icon.png"] = result[icon_folder / "AppIcon.png"]
    return result


def validate(expected: dict[Path, Image.Image]) -> list[dict]:
    records = []
    for path, target in expected.items():
        with Image.open(path) as actual:
            actual.load()
            assert actual.size == target.size, f"Wrong size: {path}"
            assert actual.mode == target.mode, f"Wrong mode: {path}"
            assert actual.info.get("icc_profile"), f"Missing sRGB profile: {path}"
            difference = ImageChops.difference(actual, target)
            assert all(high == 0 for _, high in difference.getextrema()), path
            record = {
                "file": str(path.relative_to(ROOT)),
                "size": list(actual.size),
                "mode": actual.mode,
                "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            }
            if actual.mode == "RGBA":
                alpha = actual.getchannel("A")
                bounds = alpha.point(lambda value: 255 if value > 127 else 0).getbbox()
                assert bounds
                assert bounds[0] > 0 and bounds[1] > 0
                assert bounds[2] < actual.width
                if path.parent.name == "WidgetMarkInline.imageset":
                    assert bounds[3] <= actual.height
                else:
                    assert bounds[3] < actual.height
                record["visibleBounds"] = list(bounds)
            records.append(record)
    for catalog in CATALOGS:
        for name in ["WidgetMark", "WidgetMarkSmall", "WidgetMarkInline"]:
            folder = catalog / f"{name}.imageset"
            metadata = json.loads((folder / "Contents.json").read_text())
            assert metadata["properties"]["template-rendering-intent"] == "template"
            assert {image["scale"] for image in metadata["images"]} == {"1x", "2x", "3x"}
            for image in metadata["images"]:
                assert (folder / image["filename"]) in expected
    app_icons = json.loads(
        (CATALOGS[0] / "AppIcon.appiconset/Contents.json").read_text()
    )
    variants = {
        image.get("appearances", [{}])[0].get("value", "any"): image
        for image in app_icons["images"]
    }
    assert set(variants) == {"any", "dark", "tinted"}
    for variant in variants.values():
        assert variant["size"] == "1024x1024"
        assert (CATALOGS[0] / "AppIcon.appiconset" / variant["filename"]) in expected
    charge_folder = CATALOGS[0] / "ChargeMark.imageset"
    charge_metadata = json.loads((charge_folder / "Contents.json").read_text())
    assert charge_metadata["properties"]["template-rendering-intent"] == "original"
    for filename, digest in CHARGE_HASHES.items():
        path = charge_folder / filename
        assert hashlib.sha256(path.read_bytes()).hexdigest() == digest
    return records


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Validate without writing")
    arguments = parser.parse_args()
    renderer = load_renderer()
    expected = images(renderer)
    if not arguments.check:
        for path, image in expected.items():
            path.parent.mkdir(parents=True, exist_ok=True)
            renderer.save_png(image, path)
    records = validate(expected)
    if not arguments.check:
        report = {
            "selectedVariant": "a",
            "files": records,
            "originalChargeMarkSHA256": CHARGE_HASHES,
            "layout": {
                "appChargeMark": "original-layered-asset",
                "appChargeMarkFrame": 108.8,
                "lockRectangularMarkFrame": 36,
                "lockRectangularMarkVisibleHeight": 28.8,
                "lockInlineLayout": "system-label",
                "lockInlineCanvasPoints": [22, 22],
                "lockInlineArtworkDownshiftPoints": 1.1,
            },
        }
        destination = BRAND / "integration"
        destination.mkdir(exist_ok=True)
        (destination / "assets-validation.json").write_text(
            json.dumps(report, indent=2) + "\n"
        )
    print(
        f"Brand A: {len(records)} images validated; "
        "original layered long-press mark preserved separately."
    )


if __name__ == "__main__":
    main()
