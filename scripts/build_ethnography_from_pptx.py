#!/usr/bin/env python3
"""
Rebuild assets/content/ethnography from Ethnography PPTX files.

Three sub-topics: Bemba Initiation, Mukanda Initiation, and The Nyau.

Usage:
  PYTHONPATH=scripts .venv/bin/python scripts/build_ethnography_from_pptx.py \
    --pptx-dir "/path/to/Ethorgraphy"
"""

from __future__ import annotations

import argparse
import json
import shutil
from pathlib import Path

from pptx import Presentation

from pptx_build_common import pubspec_entries, save_picture, slug, write_topic
from pptx_shapes import slide_plain_text, walk_shapes

SECTION_ID = "ethnography"
ACCENT = "#A8312D"
INTRO = "The peoples of Zambia — material culture, language, ritual life."

PPTX_CONFIG = [
    {
        "file": "BEMBA INITIATION CEREMONY.pptx",
        "title": "Bemba Initiation Ceremony",
        "id": "sub_bemba",
    },
    {
        "file": "MUKANDA INICIATION CEREMONY.pptx",
        "title": "Mukanda Initiation Ceremony",
        "id": "sub_mukanda",
    },
    {
        "file": "THE NYAU.pptx",
        "title": "The Nyau",
        "id": "sub_nyau",
    },
]


def extract_slide_images(slide, images_dir: Path) -> list[str]:
    """Extract all images from a slide into images_dir."""
    paths: list[str] = []
    img_no = 1

    def on_picture(shape, paths_list=paths, counter=[img_no]):
        dest = images_dir / f"{counter[0]:02d}.jpg"
        save_picture(shape, dest)
        paths_list.append(f"images/{dest.name}")
        counter[0] += 1

    walk_shapes(slide.shapes, on_picture=on_picture)
    return paths


def parse_slide_content(parts: list[str]) -> tuple[str, str]:
    """Parse slide text parts into title and body."""
    if not parts:
        return "", ""
    
    if len(parts) == 1:
        text = parts[0]
        if len(text) <= 80:
            return text, ""
        cut = text.find(". ", 40)
        if cut > 0:
            return text[:cut + 1].strip(), text[cut + 2:].strip()
        return text[:80].strip() + "...", text
    
    short_parts = [p for p in parts if len(p) <= 80]
    long_parts = [p for p in parts if len(p) > 80]
    
    if short_parts and long_parts:
        title = short_parts[0]
        body = " ".join(long_parts)
    elif len(short_parts) >= 2:
        title = short_parts[0]
        body = " ".join(short_parts[1:])
    else:
        title = parts[0][:80] if len(parts[0]) > 80 else parts[0]
        body = " ".join(parts[1:]) if len(parts) > 1 else ""
    
    return title, body


def build_topic(pptx_path: Path, topic_id: str, title: str, topic_dir: Path) -> str | None:
    """Build a single ethnography topic from a PPTX. Returns path to card image."""
    print(f"  Processing: {pptx_path.name}")
    pres = Presentation(str(pptx_path))
    
    images_dir = topic_dir / "images"
    images_dir.mkdir(parents=True, exist_ok=True)
    
    slides: list[dict] = []
    card_image: str | None = None
    img_counter = [1]
    
    for i, slide in enumerate(pres.slides, start=1):
        parts = [p.strip() for p in slide_plain_text(slide) if p.strip()]
        slide_title, slide_body = parse_slide_content(parts)
        
        slide_images: list[str] = []
        
        def on_picture(shape, imgs=slide_images, counter=img_counter, idir=images_dir):
            dest = idir / f"{counter[0]:02d}.jpg"
            save_picture(shape, dest)
            imgs.append(f"images/{dest.name}")
            counter[0] += 1
        
        walk_shapes(slide.shapes, on_picture=on_picture)
        
        if slide_images and card_image is None:
            card_image = slide_images[0]
        
        if not slide_images and not slide_title and not slide_body:
            continue
        
        if not slide_title and i == 1:
            slide_title = title
        
        if slide_images:
            for img_path in slide_images:
                slides.append({
                    "image": img_path,
                    "title": slide_title,
                    "body": slide_body,
                })
                slide_title = ""
                slide_body = ""
        else:
            slides.append({
                "image": "",
                "title": slide_title,
                "body": slide_body,
            })
    
    if slides:
        first_slide = slides[0]
        intro_text = first_slide.get("body", "") or first_slide.get("title", "")
        write_topic(
            topic_dir,
            topic_id=topic_id,
            title=title,
            intro=intro_text[:200] if intro_text else "",
            slides=slides,
        )
    
    print(f"    -> {len(slides)} slides, {img_counter[0] - 1} images")
    return card_image


def build(pptx_dir: Path, out: Path) -> None:
    print(f"Building {SECTION_ID} from {pptx_dir}")
    out.mkdir(parents=True, exist_ok=True)
    
    sub_topic_ids: list[str] = []
    first_card_image: str | None = None
    
    for config in PPTX_CONFIG:
        pptx_path = pptx_dir / config["file"]
        if not pptx_path.exists():
            print(f"  WARNING: {config['file']} not found, skipping")
            continue
        
        topic_id = config["id"]
        topic_dir = out / topic_id
        
        card_image = build_topic(pptx_path, topic_id, config["title"], topic_dir)
        
        if card_image:
            card_src = topic_dir / card_image
            card_dst = topic_dir / "images" / "card.jpg"
            if card_src.exists() and card_src != card_dst:
                shutil.copy(card_src, card_dst)
        
        sub_topic_ids.append(topic_id)
        
        if card_image and first_card_image is None:
            first_card_image = str(topic_dir / card_image)
    
    section = {
        "id": SECTION_ID,
        "title": "Ethnography",
        "intro": INTRO,
        "video": "video.mp4",
        "poster": "poster.jpg",
        "accent": ACCENT,
        "subTopics": sub_topic_ids,
    }
    (out / "section.json").write_text(json.dumps(section, indent=2) + "\n")
    
    if first_card_image:
        poster_src = Path(first_card_image)
        if poster_src.exists():
            shutil.copy(poster_src, out / "poster.jpg")
    
    keep = set(sub_topic_ids)
    for path in out.iterdir():
        if path.is_dir() and path.name.startswith("sub_") and path.name not in keep:
            shutil.rmtree(path)
    
    print(f"\nBuilt {len(sub_topic_ids)} ethnography topics.")
    print("\nPubspec entries (ethnography block):")
    for line in pubspec_entries(SECTION_ID, out):
        print(line)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--pptx-dir",
        default="/Users/chumamhango/Documents/Mosi-oa-tunia-presentations/Ethorgraphy",
    )
    ap.add_argument("--out", default="assets/content/ethnography")
    args = ap.parse_args()
    
    pptx_dir = Path(args.pptx_dir)
    out = Path(args.out)
    
    if not pptx_dir.exists():
        raise SystemExit(f"PPTX directory not found: {pptx_dir}")
    
    build(pptx_dir, out)
    print("Done.")


if __name__ == "__main__":
    main()
