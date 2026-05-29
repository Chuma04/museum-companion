"""Shared helpers for rebuilding section content from PowerPoint."""

from __future__ import annotations

import json
import re
from io import BytesIO
from pathlib import Path

from PIL import Image


def slug(text: str, max_len: int = 30) -> str:
    s = re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")
    return (s[:max_len] if s else "untitled")


def save_picture(shape, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    jpg = dest if dest.suffix.lower() in (".jpg", ".jpeg") else dest.with_suffix(".jpg")
    blob = shape.image.blob
    try:
        img = Image.open(BytesIO(blob))
        if img.mode in ("RGBA", "P"):
            img = img.convert("RGB")
        img.save(jpg, "JPEG", quality=88)
    except Exception:
        jpg.write_bytes(blob)


def write_topic(
    topic_dir: Path,
    *,
    topic_id: str,
    title: str,
    intro: str = "",
    slides: list[dict],
) -> None:
    topic_dir.mkdir(parents=True, exist_ok=True)
    (topic_dir / "topic.json").write_text(
        json.dumps({"id": topic_id, "title": title, "intro": intro}, indent=2) + "\n"
    )
    (topic_dir / "slides.json").write_text(
        json.dumps({"slides": slides}, indent=2) + "\n"
    )


def pubspec_entries(section_id: str, out: Path) -> list[str]:
    lines = [f"    - assets/content/{section_id}/"]
    for topic in sorted(out.iterdir()):
        if topic.is_dir() and topic.name.startswith("sub_"):
            lines.append(f"    - assets/content/{section_id}/{topic.name}/")
            if (topic / "images").is_dir() and any((topic / "images").iterdir()):
                lines.append(f"    - assets/content/{section_id}/{topic.name}/images/")
    return lines


def parse_snake_slide_text(text: str) -> tuple[str, str]:
    """Split species heading from descriptive body."""
    text = " ".join(text.split())
    for sep in (" – ", " — ", " - "):
        if sep in text:
            head, tail = text.split(sep, 1)
            return head.strip(), tail.strip()
    match = re.match(r"^(.+?\))\.\s*(.+)$", text, re.DOTALL)
    if match:
        return match.group(1).strip(), match.group(2).strip()
    match = re.match(r"^(.+?)\.\s+(.+)$", text, re.DOTALL)
    if match and len(match.group(1)) <= 80:
        return match.group(1).strip(), match.group(2).strip()
    if len(text) <= 72:
        return text, ""
    cut = text.find(". ")
    if 0 < cut < 80:
        return text[: cut + 1].strip(), text[cut + 2 :].strip()
    return text[:72].strip(), text[72:].strip()
