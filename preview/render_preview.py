#!/usr/bin/env python3
"""Render the local TubePod preview page to a shareable PNG."""
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
PAGE = ROOT / "preview/index.html"
OUTPUT = ROOT / "preview/tubepod-page-preview.png"


def main() -> None:
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=["--no-sandbox"])
        page = browser.new_page(viewport={"width": 1440, "height": 1050}, device_scale_factor=1)
        page.goto(PAGE.as_uri(), wait_until="networkidle")
        page.screenshot(path=str(OUTPUT), full_page=True)
        browser.close()
    print(f"OK prévia: {OUTPUT}")


if __name__ == "__main__":
    main()
