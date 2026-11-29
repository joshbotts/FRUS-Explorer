# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""The semantic map's look, shared by the series maps: palette, ground, type, badge and disclosures.

The palette and the ground are the app's own, so a document is the colour here that it is on the
map: `SemanticMapLens.palette(for: .clusters)` (15 hues at saturation 0.55 and brightness 0.95,
alpha 0.72, cycled by cluster id as slot = 1 + cluster % 15; slot 0, the unclustered ground, at
(0.35, 0.37, 0.42) and alpha 0.30) and `SemanticMapRenderer.backgroundClearColor`
(0.06, 0.07, 0.09).
"""
import colorsys
import os
import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFont

W, H = 3840, 2160
BG = np.array([0.06, 0.07, 0.09], dtype=np.float32)
UNCLUSTERED = (0.35, 0.37, 0.42)
POINT_ALPHA = 0.72
UNCLUSTERED_ALPHA = 0.30

TEXT = (235, 237, 242)
TEXT_DIM = (168, 173, 184)
TEXT_FAINT = (118, 124, 136)
HALO = (15, 18, 23)

# The sentences every image carries in its pixels (Planning/Visual-Marketing-Plan.md §5: "caveats
# travel in the pixels, not in a sidecar"). Each is the app's own wording, cut where noted.
ATTRIBUTION = ("Foreign Relations of the United States, published by the Office of the Historian, "
               "U.S. Department of State. Public domain.")          # AnalyticsProvenance.plateAttribution
INDEPENDENCE = ("FRUS Explorer is an independent research tool. It is not an official product of "
                "the Office of the Historian or the U.S. Department of State.")  # about.dos.disclaimer, its first two sentences
EXPERIMENTAL = ("Colors are the semantic map’s regions. This surface is experimental. The "
                "regions are detected by an AI model and a clustering algorithm, not by an editor.")
#                 semanticMap.export.caveat.experimental, without the clause on region names: no name is drawn here


def stamp(corpus_commit, map_generated, drawn):
    """The line that makes an image reproducible: the corpus, the map artifact and the run."""
    return (f"Corpus HistoryAtState/frus {corpus_commit[:9]} · semantic map of {map_generated} "
            f"· drawn {drawn} by tools/series-maps.")


def slot_rgb(k):
    """Straight (un-premultiplied) sRGB colour of palette slot k."""
    if k == 0:
        return np.array(UNCLUSTERED, dtype=np.float32)
    return np.array(colorsys.hsv_to_rgb((k - 1) / 15.0, 0.55, 0.95), dtype=np.float32)


def slot_alpha(k):
    return UNCLUSTERED_ALPHA if k == 0 else POINT_ALPHA


PALETTE = np.stack([slot_rgb(k) for k in range(16)])
ALPHAS = np.array([slot_alpha(k) for k in range(16)], dtype=np.float32)


def over_bg(k, alpha=None):
    """Slot k's colour composited once over the ground."""
    a = slot_alpha(k) if alpha is None else alpha
    return a * slot_rgb(k) + (1 - a) * BG


# ---------------------------------------------------------------- type: Inter, from static files

_WEIGHTS = {"Regular": "Inter-Regular", "Medium": "Inter-Medium",
            "SemiBold": "Inter-SemiBold", "Light": "Inter-Light"}
_FONT_CACHE = {}


def _font_dirs():
    dirs = []
    if os.environ.get("FONT_DIR"):
        dirs.append(pathlib.Path(os.environ["FONT_DIR"]).expanduser())
    dirs += [pathlib.Path("/usr/share/fonts/opentype/inter"),
             pathlib.Path("~/Library/Fonts").expanduser(), pathlib.Path("/Library/Fonts")]
    return dirs


def font_file(weight):
    """The static Inter file for a weight, or SystemExit naming where it looked."""
    stem = _WEIGHTS[weight]
    for d in _font_dirs():
        for ext in (".otf", ".ttf"):
            p = d / (stem + ext)
            if p.is_file():
                return p
    raise SystemExit(
        f"series-maps: no {stem}.otf or .ttf in {', '.join(str(d) for d in _font_dirs())}. "
        "The images are set in Inter 4's static files: unzip Inter's release from "
        "github.com/rsms/inter and point FONT_DIR at its extras/otf folder.")


def font(size, weight="Regular"):
    key = (size, weight)
    if key not in _FONT_CACHE:
        _FONT_CACHE[key] = ImageFont.truetype(str(font_file(weight)), size)
    return _FONT_CACHE[key]


def wrap(draw, text, f, width):
    """Greedy word wrap to `width` pixels in font `f`."""
    lines, line = [], ""
    for word in text.split():
        candidate = word if not line else line + " " + word
        if draw.textlength(candidate, font=f) <= width or not line:
            line = candidate
        else:
            lines.append(line)
            line = word
    if line:
        lines.append(line)
    return lines


# ---------------------------------------------------------------- output

def to_image(canvas):
    """float RGB 0..1 (H, W, 3) -> PIL image."""
    return Image.fromarray((np.clip(canvas, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")


def badge(img, icon_path, right, bottom, scale=1.0):
    """The app's icon and wordmark, as the semantic map film's poster carries them."""
    icon = Image.open(icon_path).convert("RGBA")
    size = int(136 * scale)
    icon = icon.resize((size, size), Image.LANCZOS)
    f = font(int(56 * scale))
    d = ImageDraw.Draw(img)
    word = "FRUS Explorer"
    x_text = right - d.textlength(word, font=f)
    x_icon = int(x_text - 22 * scale - size)
    y_icon = int(bottom - size)
    img.paste(icon, (x_icon, y_icon), icon)
    asc, desc = f.getmetrics()
    d.text((x_text, y_icon + size / 2 - (asc + desc) / 2 + 4 * scale), word, font=f, fill=TEXT)


def save(img, stem, out_dir, jpeg=False):
    """The 3840x2160 master and a 1920x1080 copy for slides, as PNG; JPEGs too when asked."""
    out_dir = pathlib.Path(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    half = img.resize((1920, 1080), Image.LANCZOS)
    written = []
    for image, size in ((img, "3840x2160"), (half, "1920x1080")):
        path = out_dir / f"{stem}-{size}.png"
        image.save(path, optimize=True)
        written.append(path)
        if jpeg:
            jpg = out_dir / f"{stem}-{size}.jpg"
            image.save(jpg, quality=90, subsampling=0)
            written.append(jpg)
    return written
