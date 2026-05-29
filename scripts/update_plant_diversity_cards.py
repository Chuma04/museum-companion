#!/usr/bin/env python3
"""Generate card.jpg thumbnails and cardImage fields for plant_diversity."""

from __future__ import annotations

import json
import re
import shutil
from io import BytesIO
from pathlib import Path

from PIL import Image
from pptx import Presentation

from pptx_shapes import slide_plain_text, walk_shapes

ROOT = Path(__file__).resolve().parents[1] / "assets/content/plant_diversity"
PPTX = Path(
    "/Users/chumamhango/Documents/Mosi-oa-tunia-presentations/"
    "Botany content with flowchart.pptx"
)

PROVINCE_CARD_RANK = {
    "sub_07_southern": 1,
    "sub_08_western": 0,
}

PROVINCES = [
    (7, "sub_07_southern"),
    (8, "sub_08_western"),
    (9, "sub_09_north_western"),
    (10, "sub_10_luapula"),
    (11, "sub_11_northern"),
    (12, "sub_12_muchinga"),
    (13, "sub_13_eastern"),
    (14, "sub_14_central"),
    (15, "sub_15_copperbelt"),
    (16, "sub_16_lusaka"),
]

# Hub home-card source slides (slide_no, picture rank).
HUB_CARD_SLIDE = {
    "sub_provinces_hub": (6, 0),
    "sub_importance_hub": (18, 0),
    "sub_threats_hub": (24, 0),
    "sub_conservation_hub": (32, 0),
    "sub_protected_hub": (33, 0),
}

TOP_CARD = {
    "sub_intro": "images/03.jpg",
    "sub_provinces_hub": "images/card.jpg",
    "sub_importance_hub": "images/card.jpg",
    "sub_threats_hub": "images/card.jpg",
    "sub_conservation_hub": "images/card.jpg",
    "sub_protected_hub": "images/card.jpg",
}

NUMBERED_ITEM_RE = re.compile(
    r"(?:^|\n)(\d+)\.\s*([^\n:]+?):\s*\n?",
    re.MULTILINE,
)

IMPORTANCE_SLIDE_FOR_NUM = [
    (3, 18),
    (7, 19),
    (10, 20),
    (12, 21),
]


def save_jpg(blob: bytes, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    img = Image.open(BytesIO(blob))
    if img.mode in ("RGBA", "P"):
        img = img.convert("RGB")
    img.save(dest, "JPEG", quality=88)


def collect_pictures(slide) -> list:
    pics = []

    def on_picture(shape):
        pics.append(shape)

    walk_shapes(slide.shapes, on_picture=on_picture)
    return pics


def pick_picture(slide, rank: int = 0, topic_id: str | None = None) -> bytes | None:
    pics = collect_pictures(slide)
    if not pics:
        return None
    ranked = sorted(pics, key=lambda s: int(s.width) * int(s.height), reverse=True)
    if topic_id and topic_id in PROVINCE_CARD_RANK:
        rank = PROVINCE_CARD_RANK[topic_id]
    shape = ranked[min(rank, len(ranked) - 1)]
    return shape.image.blob


def write_card_image(slide, topic_dir: Path, topic_id: str | None = None, rank: int = 0) -> None:
    blob = pick_picture(slide, rank=rank, topic_id=topic_id)
    if not blob:
        return
    save_jpg(blob, topic_dir / "images" / "card.jpg")


def patch_topic(topic_dir: Path, card_image: str) -> None:
    topic_file = topic_dir / "topic.json"
    data = json.loads(topic_file.read_text())
    data["cardImage"] = card_image
    topic_file.write_text(json.dumps(data, indent=2) + "\n")


def importance_slide_no(item_num: int) -> int:
    for max_num, slide_no in IMPORTANCE_SLIDE_FOR_NUM:
        if item_num <= max_num:
            return slide_no
    return 21


def update_importance_from_slides(prs) -> None:
    slide_blobs: dict[int, bytes] = {}
    for slide_no in (18, 19, 20, 21):
        blob = pick_picture(prs.slides[slide_no - 1])
        if blob:
            slide_blobs[slide_no] = blob

    for topic_dir in sorted(ROOT.glob("sub_imp_*")):
        m = re.search(r"sub_imp_(\d+)_", topic_dir.name)
        if not m:
            continue
        item_num = int(m.group(1))
        slide_no = importance_slide_no(item_num)
        blob = slide_blobs.get(slide_no)
        if not blob:
            continue
        images = topic_dir / "images"
        images.mkdir(parents=True, exist_ok=True)
        save_jpg(blob, images / "card.jpg")
        save_jpg(blob, images / "01.jpg")
        patch_topic(topic_dir, "images/card.jpg")


def main() -> None:
    prs = Presentation(str(PPTX))

    for slide_no, topic_id in PROVINCES:
        topic_dir = ROOT / topic_id
        write_card_image(prs.slides[slide_no - 1], topic_dir, topic_id)
        patch_topic(topic_dir, "images/card.jpg")

    for topic_id, (slide_no, rank) in HUB_CARD_SLIDE.items():
        topic_dir = ROOT / topic_id
        topic_dir.mkdir(parents=True, exist_ok=True)
        (topic_dir / "images").mkdir(exist_ok=True)
        write_card_image(prs.slides[slide_no - 1], topic_dir, rank=rank)
        patch_topic(topic_dir, "images/card.jpg")

    update_importance_from_slides(prs)

    for topic_id, rel in TOP_CARD.items():
        patch_topic(ROOT / topic_id, rel)

    # Threats, conservation, protected: card mirrors the topic's slide image.
    for prefix in ("sub_thr_", "sub_con_", "sub_prot_"):
        for topic_dir in sorted(ROOT.glob(f"{prefix}*")):
            slide_img = topic_dir / "images" / "01.jpg"
            if not slide_img.exists():
                continue
            card = topic_dir / "images" / "card.jpg"
            shutil.copy(slide_img, card)
            patch_topic(topic_dir, "images/card.jpg")

    print("Updated card images for plant_diversity")


if __name__ == "__main__":
    main()
