"""Simple API test script.

Usage:
    python test_api.py path/to/chest_xray.jpg
"""

from __future__ import annotations

import base64
import sys
from pathlib import Path

import requests


def main() -> None:
    if len(sys.argv) < 2:
        print("Usage: python test_api.py path/to/chest_xray.jpg")
        raise SystemExit(1)

    image_path = Path(sys.argv[1])
    if not image_path.exists():
        print(f"Image not found: {image_path}")
        raise SystemExit(1)

    url = "http://127.0.0.1:8000/analyze"

    with image_path.open("rb") as f:
        files = {"file": (image_path.name, f, "image/jpeg")}
        response = requests.post(url, files=files, timeout=180)

    print("Status:", response.status_code)
    data = response.json()

    print("\nReport:")
    print(data.get("report"))

    print("\nHighlights:")
    for item in data.get("highlights", []):
        print("-", item)

    heatmap = data.get("heatmap", "")
    print("\nHeatmap base64 length:", len(heatmap))

    if heatmap:
        output_path = Path("heatmap_output.png")
        output_path.write_bytes(base64.b64decode(heatmap))
        print("Saved heatmap:", output_path)


if __name__ == "__main__":
    main()
