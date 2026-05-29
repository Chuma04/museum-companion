"""
Extract content from the museum's pptx/docx files into the bundled
assets/content/ tree.

Usage:
  python3 -m venv .venv && source .venv/bin/activate
  pip install -r scripts/requirements.txt
  python scripts/extract_content.py \
    --source /Users/chumamhango/Documents/Mosi-oa-tunia-presentations \
    --videos /Users/chumamhango/Documents/Mosi-oa-tunia-presentations/drive-download-20260515T120307Z-3-001 \
    --out assets/content

This produces a rough draft. Each pptx maps to one section. Slide clusters
become sub-topics — you must regroup them by hand after running.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
from pathlib import Path

from pptx import Presentation
from PIL import Image
import io

from pptx_shapes import walk_shapes


# Maps source filename -> (section_id, expected video filename)
PPTX_TO_SECTION = {
    "David Livingstone PPT.pptx": ("david_livingstone", "David Livingstone-2.mp4"),
    "JICA Entomology content.pptx": ("entomology", "Entomology.mp4"),
    "JICA snakes powerpoint.pptx": ("snakes_gallery", "Snakes Gallery-.mp4"),
    "Botany content with flowchart.pptx": ("plant_diversity", "Plant Diversity.mp4"),
}

SECTION_TITLES = {
    "david_livingstone": "David Livingstone",
    "entomology": "Entomology",
    "ethnography": "Ethnography",
    "plant_diversity": "Plant Diversity",
    "snakes_gallery": "Snakes Gallery",
}

SECTION_ACCENTS = {
    "david_livingstone": "#8C5A2B",
    "entomology": "#C8581F",
    "ethnography": "#A8312D",
    "plant_diversity": "#5A7A2F",
    "snakes_gallery": "#7A4A24",
}


def slug(text: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")
    return s or "untitled"


def _is_punctuation_only(text: str) -> bool:
    return not re.sub(r"[\s\W_]+", "", text, flags=re.UNICODE)


def _is_curator_note(text: str) -> bool:
    upper = text.upper()
    return (
        upper.startswith("SLIDE ")
        or "MUST FORM" in upper
        or "SHOULD BE" in upper
        or "MY EXPECTIONS" in upper
        or "PLEASE ADD" in upper
    )


def _is_likely_title(text: str) -> bool:
    if _is_punctuation_only(text) or _is_curator_note(text):
        return False
    if len(text) > 80:
        return False
    letters = re.sub(r"[^A-Za-z]", "", text)
    if letters and letters.isupper() and len(text) <= 72:
        return True
    if len(text) <= 60 and text.count(".") <= 1:
        return True
    return len(text) <= 40


def extract_slide_text(slide) -> tuple[str, str]:
    """Returns (title, body) from a slide's text frames (including groups)."""
    title = ""
    paragraphs: list[str] = []

    def on_text(shape, text):
        nonlocal title
        if _is_punctuation_only(text) or _is_curator_note(text):
            return
        is_title_placeholder = (
            getattr(shape, "is_placeholder", False)
            and shape.is_placeholder
            and shape.placeholder_format.idx == 0
        )
        if not title and is_title_placeholder:
            title = text
        else:
            paragraphs.append(text)

    walk_shapes(slide.shapes, on_text=on_text)

    if title and (_is_punctuation_only(title) or _is_curator_note(title)):
        paragraphs.insert(0, title)
        title = ""

    if not title and paragraphs:
        candidates = [p for p in paragraphs if _is_likely_title(p)]
        if candidates:
            title = candidates[0]
            paragraphs = [p for p in paragraphs if p != title]
        elif len(paragraphs[0]) <= 80 and not _is_curator_note(paragraphs[0]):
            title = paragraphs.pop(0)

    if not title:
        title = "Untitled"

    return title, " ".join(paragraphs)


def extract_slide_images(slide, dest_dir: Path, slide_index: int) -> list[str]:
    """Saves all picture shapes (including inside groups) to dest_dir."""
    paths: list[str] = []
    img_no = 1

    def on_picture(shape):
        nonlocal img_no
        try:
            image = shape.image
            ext = image.ext.lower() if image.ext else "jpg"
            if ext == "jpeg":
                ext = "jpg"
            filename = f"slide{slide_index:02d}_{img_no:02d}.{ext}"
            (dest_dir / filename).write_bytes(image.blob)
            paths.append(f"images/{filename}")
            img_no += 1
        except Exception as e:
            print(f"  ! could not extract image on slide {slide_index}: {e}")

    walk_shapes(slide.shapes, on_picture=on_picture)
    return paths


def process_pptx(pptx_path: Path, out_section_dir: Path, section_id: str):
    print(f"Processing {pptx_path.name} -> {section_id}")
    pres = Presentation(pptx_path)
    out_section_dir.mkdir(parents=True, exist_ok=True)

    # One sub-topic per slide (rough draft). Curator regroups manually after.
    sub_topic_ids: list[str] = []
    for i, slide in enumerate(pres.slides, start=1):
        title, body = extract_slide_text(slide)
        topic_id = f"sub_{i:02d}_{slug(title)[:30]}"
        topic_dir = out_section_dir / topic_id
        images_dir = topic_dir / "images"
        images_dir.mkdir(parents=True, exist_ok=True)

        images = extract_slide_images(slide, images_dir, i)
        # Rename to sequential images/01.jpg, 02.jpg ... for predictability
        for n, rel in enumerate(images, start=1):
            old = topic_dir / rel
            new = topic_dir / "images" / f"{n:02d}{old.suffix}"
            if old != new:
                old.rename(new)
        sequential = [f"images/{n:02d}.jpg" for n in range(1, len(images) + 1)] or []

        (topic_dir / "topic.json").write_text(json.dumps({
            "id": topic_id,
            "title": title,
            "intro": "",
        }, indent=2))

        slides_payload = {
            "slides": [
                {"image": img, "title": title, "body": body}
                for img in (sequential or [""])
            ],
        }
        (topic_dir / "slides.json").write_text(json.dumps(slides_payload, indent=2))
        sub_topic_ids.append(topic_id)

    # section.json
    (out_section_dir / "section.json").write_text(json.dumps({
        "id": section_id,
        "title": SECTION_TITLES[section_id],
        "intro": "",
        "video": "video.mp4",
        "poster": "poster.jpg",
        "accent": SECTION_ACCENTS[section_id],
        "subTopics": sub_topic_ids,
    }, indent=2))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True, help="Folder containing the .pptx files")
    ap.add_argument("--videos", required=True, help="Folder containing the section .mp4 files")
    ap.add_argument("--out", required=True, help="assets/content/")
    ap.add_argument(
        "--videos-out",
        required=True,
        help="kiosk_content/ — videos go here, NOT in the APK bundle",
    )
    args = ap.parse_args()

    source = Path(args.source)
    videos = Path(args.videos)
    out = Path(args.out)
    videos_out = Path(args.videos_out)
    out.mkdir(parents=True, exist_ok=True)
    videos_out.mkdir(parents=True, exist_ok=True)

    # sections.json
    sections_payload = {
        "version": 1,
        "sections": [
            {"id": sid, "title": title, "shortTitle": title.split(" ")[0]}
            for sid, title in SECTION_TITLES.items()
        ],
    }
    (out / "sections.json").write_text(json.dumps(sections_payload, indent=2))

    for pptx_name, (section_id, video_name) in PPTX_TO_SECTION.items():
        pptx_path = source / pptx_name
        if not pptx_path.exists():
            print(f"WARN missing {pptx_path}")
            continue
        section_dir = out / section_id
        process_pptx(pptx_path, section_dir, section_id)
        video_src = videos / video_name
        if video_src.exists():
            video_section_dir = videos_out / section_id
            video_section_dir.mkdir(parents=True, exist_ok=True)
            shutil.copy(video_src, video_section_dir / "video.mp4")
        # Poster: first image from the first sub-topic, if any
        first_img = next(section_dir.rglob("images/01.jpg"), None)
        if first_img:
            shutil.copy(first_img, section_dir / "poster.jpg")

    print("Done. Hand-curate the result before shipping.")


if __name__ == "__main__":
    main()
