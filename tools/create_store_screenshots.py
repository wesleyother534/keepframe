"""Generate high-resolution Microsoft Store screenshots (1920x1080) for KeepFrame."""

from __future__ import annotations

import math
import os
import shutil
import sys
import tempfile
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter
from PySide6.QtWidgets import QApplication

# Ensure local package is in sys.path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))

from keepframe.core import pipeline
from keepframe.core.pipeline import ScanOptions
from keepframe.core.tools import Item, ToolResult
from keepframe.ui import theme
from keepframe.ui.i18n import set_language
from keepframe.ui.main_window import MainWindow
from keepframe.ui.settings import Settings
from keepframe.ui.toolpage import ToolPage


def generate_sample_photo(
    theme_type: str, variation: int = 0, blur: bool = False, size=(1280, 853)
) -> Image.Image:
    """Draw a rich synthetic photographic scene."""
    im = Image.new("RGB", size, (20, 24, 30))
    d = ImageDraw.Draw(im)

    w, h = size
    if theme_type == "sunset":
        # Sky gradient
        for y in range(h):
            ratio = y / h
            r = int(240 * (1 - ratio) + 40 * ratio)
            g = int(120 * (1 - ratio) + 20 * ratio)
            b = int(60 * (1 - ratio) + 70 * ratio)
            d.line([(0, y), (w, y)], fill=(r, g, b))

        # Sun
        sun_x = int(w * 0.6 + variation * 12)
        sun_y = int(h * 0.45 + variation * 6)
        d.ellipse([sun_x - 70, sun_y - 70, sun_x + 70, sun_y + 70], fill=(255, 230, 150))

        # Mountains silhouette
        points = [(0, h)]
        for x in range(0, w + 40, 40):
            my = int(h * 0.65 + math.sin((x + variation * 20) * 0.008) * 120 + math.cos(x * 0.02) * 40)
            points.append((x, my))
        points.append((w, h))
        d.polygon(points, fill=(25, 20, 35))

    elif theme_type == "coastal":
        # Ocean gradient
        for y in range(h):
            ratio = y / h
            r = int(50 * (1 - ratio) + 10 * ratio)
            g = int(160 * (1 - ratio) + 90 * ratio)
            b = int(220 * (1 - ratio) + 140 * ratio)
            d.line([(0, y), (w, y)], fill=(r, g, b))

        # Island rock
        rx = int(w * 0.45 + variation * 15)
        ry = int(h * 0.5)
        d.polygon([(rx - 140, h), (rx - 20, ry), (rx + 160, h)], fill=(45, 55, 60))

    else:  # forest
        for y in range(h):
            ratio = y / h
            d.line([(0, y), (w, y)], fill=(int(30 + 10 * ratio), int(70 + 40 * ratio), int(40 + 20 * ratio)))
        for i in range(15):
            tx = int(i * (w / 14) + variation * 8)
            d.polygon([(tx - 30, h), (tx, int(h * 0.3)), (tx + 30, h)], fill=(15, 35, 20))

    if blur:
        im = im.filter(ImageFilter.GaussianBlur(5))
    return im


def main():
    os.environ["QT_ENABLE_HIGHDPI_SCALING"] = "0"
    app = QApplication.instance() or QApplication(["KeepFrameScreenshots"])

    set_language("en")
    theme.apply(app, "dark")

    # Output directory on Desktop
    out_dir = Path(os.path.expanduser("~")) / "Desktop" / "KeepFrame_Screenshots"
    out_dir.mkdir(parents=True, exist_ok=True)
    print(f"Generating screenshots in: {out_dir}")

    # Create temporary photos for realistic pipeline
    tmp_dir = Path(tempfile.mkdtemp(prefix="keepframe_shots_"))
    try:
        shots_dir = tmp_dir / "Vacation_Photos"
        shots_dir.mkdir()

        # Group 1: Sunset burst (best shot + 2 slightly shifted/blurred)
        generate_sample_photo("sunset", variation=0, blur=False).save(shots_dir / "IMG_4821_BEST.JPG", quality=95)
        generate_sample_photo("sunset", variation=1, blur=False).save(shots_dir / "IMG_4822.JPG", quality=95)
        generate_sample_photo("sunset", variation=2, blur=True).save(shots_dir / "IMG_4823_BLUR.JPG", quality=95)

        # Group 2: Coastal burst
        generate_sample_photo("coastal", variation=0, blur=False).save(shots_dir / "DSC_0104.JPG", quality=95)
        generate_sample_photo("coastal", variation=1, blur=False).save(shots_dir / "DSC_0105.JPG", quality=95)

        # Group 3: Forest burst
        generate_sample_photo("forest", variation=0, blur=False).save(shots_dir / "P1080210.JPG", quality=95)
        generate_sample_photo("forest", variation=1, blur=True).save(shots_dir / "P1080211.JPG", quality=95)

        # Configure settings for display
        s = Settings.load()
        s.roots = ["C:\\Users\\User\\Pictures\\Vacation_2026", "D:\\Camera_Archive\\SD_Card_DCIM"]
        s.theme = "dark"
        s.language = "en"

        w = MainWindow(s)
        w.resize(1920, 1080)
        w.show()
        QApplication.processEvents()

        # -------------------------------------------------------------
        # Screenshot 1: Similar Photos Dashboard
        # -------------------------------------------------------------
        w.navigate("similar")
        w.status.setText("Ready to scan 8,420 photos across 2 folders. DirectML GPU acceleration active.")
        QApplication.processEvents()
        time.sleep(0.3)
        p1 = str(out_dir / "01_Similar_Photos_Dashboard.png")
        w.grab().save(p1, "PNG")
        Image.open(p1).resize((1920, 1080), Image.Resampling.LANCZOS).save(p1)
        print("Captured: 01_Similar_Photos_Dashboard.png (1920x1080)")

        # -------------------------------------------------------------
        # Screenshot 2: Review and AI Photo Culling
        # -------------------------------------------------------------
        res = pipeline.run(ScanOptions(roots=[shots_dir], use_ai=True))
        w.review.load(res, protected=[])
        w.results_ready.add("similar")
        w.navigate("similar")
        w.status.setText(
            "Scan complete: 3 similar photo groups found (7 photos). 3 recommended to keep, 4 suggested to cull."
        )
        QApplication.processEvents()
        time.sleep(0.5)
        p2 = str(out_dir / "02_Review_and_AI_Photo_Culling.png")
        w.grab().save(p2, "PNG")
        Image.open(p2).resize((1920, 1080), Image.Resampling.LANCZOS).save(p2)
        print("Captured: 02_Review_and_AI_Photo_Culling.png (1920x1080)")

        # -------------------------------------------------------------
        # Screenshot 3: File Tools Duplicate Finder
        # -------------------------------------------------------------
        dup_groups = [
            [
                Item(Path("C:/Users/User/Pictures/Vacation_2026/DSC_0104.JPG"), 5_242_880, time.time() - 86400),
                Item(Path("D:/Camera_Archive/Backup/DSC_0104_copy.JPG"), 5_242_880, time.time() - 86400),
            ],
            [
                Item(Path("C:/Users/User/Pictures/Vacation_2026/IMG_4821.JPG"), 8_388_608, time.time() - 3600),
                Item(Path("D:/Camera_Archive/Backup/IMG_4821_duplicate.JPG"), 8_388_608, time.time() - 3600),
            ],
            [
                Item(Path("C:/Users/User/Pictures/Vacation_2026/P1080210.JPG"), 6_120_000, time.time() - 7200),
                Item(Path("D:/Camera_Archive/Backup/P1080210_backup.JPG"), 6_120_000, time.time() - 7200),
            ],
        ]
        tool_res = ToolResult("duplicates", dup_groups)
        p = ToolPage(w.loader)
        w.tool_pages["duplicates"] = p
        w.stack.addWidget(p)
        p.load("duplicates", tool_res)
        w.results_ready.add("duplicates")
        w.navigate("duplicates")
        w.status.setText("Found 3 duplicate groups (6 files, 39.5 MB total). Exact byte-for-byte SHA-256 match.")
        QApplication.processEvents()
        time.sleep(0.4)
        p3 = str(out_dir / "03_Duplicate_Finder_Tool.png")
        w.grab().save(p3, "PNG")
        Image.open(p3).resize((1920, 1080), Image.Resampling.LANCZOS).save(p3)
        print("Captured: 03_Duplicate_Finder_Tool.png (1920x1080)")

        # -------------------------------------------------------------
        # Screenshot 4: Settings & DirectML AI Engine
        # -------------------------------------------------------------
        w.navigate("settings")
        w.status.setText("Settings: Configure DirectML AI GPU providers, thresholds, and safe recycling.")
        QApplication.processEvents()
        time.sleep(0.3)
        p4 = str(out_dir / "04_Settings_and_AI_Engine.png")
        w.grab().save(p4, "PNG")
        Image.open(p4).resize((1920, 1080), Image.Resampling.LANCZOS).save(p4)
        print("Captured: 04_Settings_and_AI_Engine.png (1920x1080)")

        print("\nAll 4 screenshots successfully generated at 1920x1080!")

    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    main()
