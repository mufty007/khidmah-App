"""Turns raw phone screenshots into Play Store phone screenshots.

Play rejects screenshots longer than 2:1, and modern phones capture taller
than that (e.g. 1080x2340). This frames each one on a Nightfall background
with a caption, at 1080x1920 (9:16).

Usage (from the project folder):
    python store/frame_screenshots.py

Input:   store/raw/*.png|jpg, framed in name order.
         Captions come from store/raw/captions.txt, one "file name | caption"
         per line; a file without one uses its name.
Output:  store/screenshots/<same name>.png

Renders with headless Microsoft Edge so the caption uses the app's font.
"""

from __future__ import annotations

import base64
import html
import subprocess
import sys
import tempfile
from pathlib import Path

STORE = Path(__file__).resolve().parent
RAW = STORE / "raw"
OUT = STORE / "screenshots"
EDGE = Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe")
W, H = 1080, 1920

TEMPLATE = """<!DOCTYPE html><html><head><meta charset="utf-8">
<link href="https://fonts.googleapis.com/css2?family=Outfit:wght@600;800&display=block" rel="stylesheet">
<style>
html,body{{margin:0;width:{w}px;height:{h}px;overflow:hidden}}
body{{background:radial-gradient(110% 70% at 50% 8%,#3a2c86 0%,#261D4D 45%,#1C1538 80%);
  font-family:Outfit,sans-serif;display:flex;flex-direction:column;align-items:center}}
h1{{margin:110px 80px 0;color:#fff;font-weight:800;font-size:74px;line-height:1.08;
  letter-spacing:-1.5px;text-align:center}}
h1 em{{font-style:normal;color:#FFB23E}}
.phone{{margin-top:70px;width:690px;flex:none;border-radius:64px;padding:14px;background:#0E0A22;
  box-shadow:0 40px 90px rgba(0,0,0,.5),0 0 0 2px rgba(185,174,234,.22)}}
.phone img{{display:block;width:100%;border-radius:50px}}
</style></head><body>
<h1>{caption}</h1>
<div class="phone"><img src="data:image/{fmt};base64,{data}"></div>
</body></html>"""


def captions() -> dict[str, str]:
    path = RAW / "captions.txt"
    if not path.exists():
        return {}
    result = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "|" in line and not line.lstrip().startswith("#"):
            name, text = line.split("|", 1)
            result[name.strip()] = text.strip()
    return result


def caption_html(text: str) -> str:
    """Escapes text; *words* in asterisks are highlighted in amber."""
    parts = html.escape(text).split("*")
    return "".join(f"<em>{p}</em>" if i % 2 else p for i, p in enumerate(parts))


def main() -> int:
    if not EDGE.exists():
        print(f"Microsoft Edge not found at {EDGE}")
        return 1
    shots = sorted(
        p for p in RAW.glob("*") if p.suffix.lower() in (".png", ".jpg", ".jpeg")
    )
    if not shots:
        print(f"No screenshots in {RAW}")
        return 1
    OUT.mkdir(exist_ok=True)
    texts = captions()
    with tempfile.TemporaryDirectory() as tmp:
        for shot in shots:
            fmt = "png" if shot.suffix.lower() == ".png" else "jpeg"
            page = Path(tmp) / f"{shot.stem}.html"
            page.write_text(
                TEMPLATE.format(
                    w=W,
                    h=H,
                    caption=caption_html(texts.get(shot.name, shot.stem)),
                    fmt=fmt,
                    data=base64.b64encode(shot.read_bytes()).decode(),
                ),
                encoding="utf-8",
            )
            target = OUT / f"{shot.stem}.png"
            subprocess.run(
                [
                    str(EDGE),
                    "--headless=new",
                    "--disable-gpu",
                    "--hide-scrollbars",
                    "--force-device-scale-factor=1",
                    "--virtual-time-budget=5000",
                    f"--window-size={W},{H}",
                    f"--screenshot={target}",
                    page.as_uri(),
                ],
                check=True,
                capture_output=True,
            )
            print(f"{target.relative_to(STORE.parent)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
