#!/usr/bin/env python3
"""
Rebuild assets/content/entomology from JICA Entomology content.pptx, then curate.

Usage:
  PYTHONPATH=scripts .venv/bin/python scripts/build_entomology_from_pptx.py \\
    --pptx "/path/JICA Entomology content.pptx"
"""

from __future__ import annotations

import argparse
import json
import shutil
from pathlib import Path

from pptx import Presentation

from extract_content import extract_slide_text
from pptx_build_common import save_picture, slug, write_topic
from pptx_shapes import walk_shapes

import curate_entomology

SECTION_ID = "entomology"
ACCENT = "#C8581F"
TITLE = "Entomology"


def is_curator_note(text: str) -> bool:
    upper = text.upper()
    return (
        upper.startswith("SLIDE ")
        or "MUST FORM" in upper
        or "SHOULD BE" in upper
        or "MY EXPECTIONS" in upper
        or "PLEASE ADD" in upper
    )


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


def draft_from_pptx(pptx: Path, out: Path) -> None:
    print(f"Extracting draft from {pptx.name}")
    pres = Presentation(str(pptx))
    out.mkdir(parents=True, exist_ok=True)

    sub_topic_ids: list[str] = []
    for i, slide in enumerate(pres.slides, start=1):
        title, body = extract_slide_text(slide)
        if is_curator_note(title):
            continue
        topic_id = f"sub_{i:02d}_{slug(title)}"
        topic_dir = out / topic_id
        images_dir = topic_dir / "images"
        images_dir.mkdir(parents=True, exist_ok=True)
        images = extract_slide_images(slide, images_dir)
        slides = [
            {"image": img, "title": title, "body": body}
            for img in (images or [""])
        ]
        write_topic(topic_dir, topic_id=topic_id, title=title, slides=slides)
        sub_topic_ids.append(topic_id)

    # Placeholder section until curation runs
    (out / "section.json").write_text(
        json.dumps(
            {
                "id": SECTION_ID,
                "title": TITLE,
                "intro": "",
                "video": "video.mp4",
                "poster": "poster.jpg",
                "accent": ACCENT,
                "subTopics": sub_topic_ids,
            },
            indent=2,
        )
        + "\n"
    )


def cleanup_orphans(out: Path, keep: set[str]) -> None:
    for path in out.iterdir():
        if path.is_dir() and path.name.startswith("sub_") and path.name not in keep:
            shutil.rmtree(path)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--pptx",
        default="/Users/chumamhango/Documents/Mosi-oa-tunia-presentations/JICA Entomology content.pptx",
    )
    ap.add_argument("--out", default="assets/content/entomology")
    args = ap.parse_args()

    pptx = Path(args.pptx)
    out = Path(args.out)
    if not pptx.exists():
        raise SystemExit(f"PPTX not found: {pptx}")

    poster = out / "poster.jpg"
    poster_bytes = poster.read_bytes() if poster.exists() else None

    draft_from_pptx(pptx, out)
    print("Running entomology curation…")
    curate_entomology.main()

    keep = set(json.loads((out / "section.json").read_text())["subTopics"])
    cleanup_orphans(out, keep)

    first_img = out / "sub_01_entomology_section_insects" / "images" / "01.jpg"
    if first_img.exists():
        shutil.copy(first_img, out / "poster.jpg")
    elif poster_bytes:
        poster.write_bytes(poster_bytes)

    from pptx_build_common import pubspec_entries

    print("\nPubspec (entomology block):")
    for line in pubspec_entries(SECTION_ID, out):
        print(line)
    print("Done.")


if __name__ == "__main__":
    main()
