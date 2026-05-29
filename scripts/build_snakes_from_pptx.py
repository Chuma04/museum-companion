#!/usr/bin/env python3
"""
Rebuild assets/content/snakes_gallery from JICA snakes powerpoint.pptx.

One sub-topic per slide (species or snake bite management).

Usage:
  PYTHONPATH=scripts .venv/bin/python scripts/build_snakes_from_pptx.py \\
    --pptx "/path/JICA snakes powerpoint.pptx"
"""

from __future__ import annotations

import argparse
import json
import shutil
from pathlib import Path

from pptx import Presentation

from pptx_build_common import (
    parse_snake_slide_text,
    pubspec_entries,
    save_picture,
    slug,
    write_topic,
)
from pptx_shapes import slide_plain_text, walk_shapes

SECTION_ID = "snakes_gallery"
ACCENT = "#7A4A24"
INTRO = "Africa's serpents — venomous, constrictor, and harmless alike."


def extract_slide_images(slide, images_dir: Path) -> list[str]:
    paths: list[str] = []
    img_no = 1

    def on_picture(shape):
        nonlocal img_no
        dest = images_dir / f"{img_no:02d}.jpg"
        save_picture(shape, dest)
        paths.append(f"images/{dest.name}")
        img_no += 1

    walk_shapes(slide.shapes, on_picture=on_picture)
    return paths


def build(pptx: Path, out: Path) -> None:
    print(f"Building {SECTION_ID} from {pptx.name}")
    pres = Presentation(str(pptx))
    out.mkdir(parents=True, exist_ok=True)

    sub_topic_ids: list[str] = []
    for i, slide in enumerate(pres.slides, start=1):
        parts = [p.strip() for p in slide_plain_text(slide) if p.strip()]
        if not parts:
            title, body = f"Slide {i}", ""
        elif len(parts) >= 2:
            title = parts[0]
            body = " ".join(parts[1:])
            if " – " in title or " — " in title:
                head, extra = parse_snake_slide_text(title)
                title = head
                body = f"{extra} {body}".strip() if extra else body
        else:
            title, body = parse_snake_slide_text(parts[0])

        topic_id = f"sub_{i:02d}_{slug(title)}"
        topic_dir = out / topic_id
        images_dir = topic_dir / "images"
        images_dir.mkdir(parents=True, exist_ok=True)
        images = extract_slide_images(slide, images_dir)
        if i < len(pres.slides) and not images:
            print(f"  WARN slide {i}: no image extracted for {title[:50]}")
        slides = [
            {"image": img, "title": title, "body": body}
            for img in (images or [""])
        ]
        write_topic(topic_dir, topic_id=topic_id, title=title, slides=slides)
        sub_topic_ids.append(topic_id)

    section = {
        "id": SECTION_ID,
        "title": "Snakes Gallery",
        "intro": INTRO,
        "video": "video.mp4",
        "poster": "poster.jpg",
        "accent": ACCENT,
        "subTopics": sub_topic_ids,
    }
    (out / "section.json").write_text(json.dumps(section, indent=2) + "\n")

    poster_src = out / sub_topic_ids[0] / "images" / "01.jpg"
    if poster_src.exists():
        shutil.copy(poster_src, out / "poster.jpg")

    # Remove stale sub_* folders from a previous build
    keep = set(sub_topic_ids)
    for path in out.iterdir():
        if path.is_dir() and path.name.startswith("sub_") and path.name not in keep:
            shutil.rmtree(path)

    print(f"Built {len(sub_topic_ids)} snake topics.")
    print("\nPubspec (snakes_gallery block):")
    for line in pubspec_entries(SECTION_ID, out):
        print(line)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--pptx",
        default="/Users/chumamhango/Documents/Mosi-oa-tunia-presentations/JICA snakes powerpoint.pptx",
    )
    ap.add_argument("--out", default="assets/content/snakes_gallery")
    args = ap.parse_args()

    pptx = Path(args.pptx)
    out = Path(args.out)
    if not pptx.exists():
        raise SystemExit(f"PPTX not found: {pptx}")
    build(pptx, out)
    print("Done.")


if __name__ == "__main__":
    main()
