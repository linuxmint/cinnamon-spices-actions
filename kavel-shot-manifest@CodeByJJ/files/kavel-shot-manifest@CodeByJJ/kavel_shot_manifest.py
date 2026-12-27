#!/usr/bin/env python3
"""Nemo action: write a local .kavel-shot.json manifest alongside selected media files."""

from __future__ import annotations

import datetime
import json
import math
import os
import shutil
import struct
import subprocess
import sys
from typing import Any, Dict, Optional, Tuple


def detect_image_dimensions(path: str) -> Optional[Tuple[int, int]]:
    """Detect PNG, JPEG, or WebP pixel dimensions using only Python stdlib."""
    try:
        with open(path, "rb") as fh:
            head = fh.read(32)
            # PNG
            if len(head) >= 24 and head[:8] == b"\x89PNG\r\n\x1a\n":
                w, h = struct.unpack(">II", head[16:24])
                return int(w), int(h)
            # WebP VP8 / VP8L / VP8X
            if len(head) >= 30 and head[:4] == b"RIFF" and head[8:12] == b"WEBP":
                chunk = head[12:16]
                if chunk == b"VP8X":
                    w = 1 + int.from_bytes(head[24:27], "little")
                    h = 1 + int.from_bytes(head[27:30], "little")
                    return w, h
                if chunk == b"VP8L":
                    bits = int.from_bytes(head[21:25], "little")
                    return (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
            # JPEG SOF0/SOF2
            if len(head) >= 2 and head[:2] == b"\xff\xd8":
                fh.seek(2)
                while True:
                    marker_start = fh.read(1)
                    if not marker_start:
                        break
                    if marker_start != b"\xff":
                        continue
                    marker = fh.read(1)
                    while marker == b"\xff":
                        marker = fh.read(1)
                    if not marker:
                        break
                    if marker[0] in (0xC0, 0xC1, 0xC2):
                        block = fh.read(7)
                        if len(block) == 7:
                            h, w = struct.unpack(">HH", block[3:7])
                            return int(w), int(h)
                        break
                    size_bytes = fh.read(2)
                    if len(size_bytes) < 2:
                        break
                    seg_len = struct.unpack(">H", size_bytes)[0]
                    if seg_len < 2:
                        break
                    fh.seek(seg_len - 2, os.SEEK_CUR)
    except OSError:
        return None
    return None


def infer_aspect_ratio(width: Optional[int], height: Optional[int]) -> str:
    """Map pixel dimensions to nearest standard Kavel framing ratio."""
    if not width or not height or width <= 0 or height <= 0:
        return "16:9"
    ratio = width / float(height)
    candidates = [("16:9", 16 / 9), ("9:16", 9 / 16), ("1:1", 1.0), ("4:3", 4 / 3), ("21:9", 21 / 9)]
    best = min(candidates, key=lambda item: abs(math.log(ratio / item[1])))
    return best[0]


def build_manifest(path: str) -> Dict[str, Any]:
    """Create a structured local Kavel shot specification manifest for path."""
    abs_path = os.path.abspath(path)
    basename = os.path.basename(abs_path)
    size_bytes = os.path.getsize(abs_path) if os.path.exists(abs_path) else 0
    dims = detect_image_dimensions(abs_path)
    width, height = dims if dims else (None, None)
    aspect_ratio = infer_aspect_ratio(width, height)
    stem = os.path.splitext(basename)[0].replace("_", " ").replace("-", " ").strip() or "scene"
    return {
        "schema": "kavel.nemo-shot-manifest/v1",
        "generated_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "source": {
            "filename": basename,
            "size_bytes": size_bytes,
            "width": width,
            "height": height,
        },
        "video_spec": {
            "aspect_ratio": aspect_ratio,
            "camera_move": "dolly-in",
            "duration_sec": 6,
            "resolution": "4k",
            "audio_enabled": True,
            "prompt": f"4K {aspect_ratio} smooth cinematic continuation of {stem} with synchronized ambient audio.",
        },
        "platform": "https://www.kavel.ai/",
    }


def export_for_files(paths: list[str]) -> list[str]:
    """Write sidecar .kavel-shot.json manifests next to each existing input path."""
    written: list[str] = []
    for raw in paths:
        if not raw or not os.path.isfile(raw):
            continue
        manifest = build_manifest(raw)
        out_path = f"{raw}.kavel-shot.json"
        with open(out_path, "w", encoding="utf-8") as fh:
            json.dump(manifest, fh, indent=2)
            fh.write("\n")
        written.append(out_path)
    return written


def main(argv: list[str]) -> int:
    written = export_for_files(argv[1:])
    if written and shutil.which("notify-send"):
        subprocess.run(
            ["notify-send", "Kavel Shot Manifest", f"Exported {len(written)} shot manifest(s)."],
            check=False,
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
