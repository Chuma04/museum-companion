#!/usr/bin/env python3
"""
Rebuild assets/content/plant_diversity from Botany content with flowchart.pptx.

Usage:
  python scripts/build_plant_diversity_from_pptx.py \\
    --pptx "/path/Botany content with flowchart.pptx"

  Intro slide 2/3 images default to assets/content/plant_diversity/intro_sources/.
  Override with --intro-ecological and --intro-map when needed.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
from io import BytesIO
from pathlib import Path

from PIL import Image
from pptx import Presentation
from pptx.enum.shapes import MSO_SHAPE_TYPE

from pptx_shapes import collect_group_blocks, slide_plain_text, walk_shapes


def collect_pictures_ordered(slide, *, by_area: bool = False) -> list:
    """Pictures on a slide (position order, or largest-first when by_area=True)."""
    pics = []

    def on_picture(shape):
        pics.append(shape)

    walk_shapes(slide.shapes, on_picture=on_picture)
    if by_area:
        return sorted(
            pics,
            key=lambda s: int(s.width) * int(s.height),
            reverse=True,
        )
    return sorted(
        pics,
        key=lambda s: (int(getattr(s, "top", 0)), int(getattr(s, "left", 0))),
    )

SECTION_ID = "plant_diversity"
ACCENT = "#5A7A2F"
REPO_ROOT = Path(__file__).resolve().parents[1]
INTRO_SOURCES = REPO_ROOT / "assets/content/plant_diversity/intro_sources"
DEFAULT_INTRO_ECOLOGICAL = INTRO_SOURCES / "ecological_regions.jpg"
DEFAULT_INTRO_MAP = INTRO_SOURCES / "vegetation_map.jpg"
INTRO_ECOLOGICAL_TITLE = "Ecological Regions"

PROVINCES = [
    (7, "sub_07_southern", "Southern"),
    (8, "sub_08_western", "Western"),
    (9, "sub_09_north_western", "North Western"),
    (10, "sub_10_luapula", "Luapula"),
    (11, "sub_11_northern", "Northern"),
    (12, "sub_12_muchinga", "Muchinga"),
    (13, "sub_13_eastern", "Eastern"),
    (14, "sub_14_central", "Central"),
    (15, "sub_15_copperbelt", "Copperbelt"),
    (16, "sub_16_lusaka", "Lusaka"),
]

PROTECTED = [
    (33, "sub_prot_forest_reserves", "Forest Reserves"),
    (34, "sub_prot_national_parks", "National Parks"),
    (35, "sub_prot_gmas", "Game Management Areas"),
    (36, "sub_prot_other", "Other Protected Areas"),
]

NUMBERED_ITEM_RE = re.compile(
    r"(?:^|\n)(\d+)\.\s*([^\n:]+?):\s*\n?",
    re.MULTILINE,
)

CONSERVATION_HEADER_RE = re.compile(
    r"(?:^|\n)([A-Z][^\n:]+?):\s*\n",
    re.MULTILINE,
)


def slug(text: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")
    return s[:40] or "item"


def is_curator_note(text: str) -> bool:
    upper = text.upper()
    return (
        upper.startswith("SLIDE ")
        or "MUST FORM" in upper
        or "SHOULD BE" in upper
        or "MY EXPECTIONS" in upper
        or "PLEASE ADD" in upper
    )


def save_picture(shape, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    jpg = dest if dest.suffix.lower() == ".jpg" else dest.with_suffix(".jpg")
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
    kind: str | None = None,
    children: list[str] | None = None,
    parent_id: str | None = None,
    slides: list[dict] | None = None,
) -> None:
    topic_dir.mkdir(parents=True, exist_ok=True)
    payload: dict = {"id": topic_id, "title": title, "intro": intro}
    if kind:
        payload["kind"] = kind
    if children:
        payload["children"] = children
    if parent_id:
        payload["parentId"] = parent_id
    (topic_dir / "topic.json").write_text(json.dumps(payload, indent=2) + "\n")
    slides_payload = {"slides": slides or []}
    (topic_dir / "slides.json").write_text(
        json.dumps(slides_payload, indent=2) + "\n"
    )


def split_numbered_items(text: str) -> list[tuple[str, str]]:
    matches = list(NUMBERED_ITEM_RE.finditer(text))
    if not matches:
        return []
    items: list[tuple[str, str]] = []
    for i, m in enumerate(matches):
        start = m.end()
        end = matches[i + 1].start() if i + 1 < len(matches) else len(text)
        title = f"{m.group(1)}. {m.group(2).strip()}"
        body = text[start:end].strip()
        items.append((title, body))
    return items


def split_conservation_blocks(text: str) -> list[tuple[str, str]]:
    """Split conservation detail slides on Title: headers."""
    text = re.sub(r"CONSERVATION MEASURES\s*", "", text, flags=re.I).strip()
    matches = list(CONSERVATION_HEADER_RE.finditer(text))
    if not matches:
        return [("Conservation", text)] if text else []
    items: list[tuple[str, str]] = []
    for i, m in enumerate(matches):
        title = m.group(1).strip()
        if title.upper() == "CONSERVATION MEASURES":
            continue
        start = m.end()
        end = matches[i + 1].start() if i + 1 < len(matches) else len(text)
        body = text[start:end].strip()
        if body:
            items.append((title, body))
    return items


def extract_province_slide(slide, topic_dir: Path) -> list[dict]:
    texts = slide_plain_text(slide)
    province_title = texts[0] if texts else "Province"
    blocks = collect_group_blocks(slide)
    slides: list[dict] = []
    img_idx = 0
    for block_texts, pics in blocks:
        if not block_texts:
            continue
        raw = block_texts[0]
        title = raw.split("–")[0].split("-")[0].strip()
        if len(title) > 80:
            title = title[:77] + "..."
        body = raw
        img_idx += 1
        rel = f"images/{img_idx:02d}.jpg"
        if pics:
            save_picture(pics[0], topic_dir / rel)
        else:
            rel = ""
        slides.append({"image": rel, "title": title, "body": body})
    if not slides and len(texts) > 1:
        slides.append(
            {
                "image": "",
                "title": province_title,
                "body": "\n\n".join(texts[1:]),
            }
        )
    return slides


def extract_slide_images(slide, images_dir: Path) -> list[str]:
    """Save all pictures on a slide into images_dir; returns slide JSON paths."""
    paths: list[str] = []
    for idx, shape in enumerate(collect_pictures_ordered(slide), start=1):
        filename = f"{idx:02d}.jpg"
        save_picture(shape, images_dir / filename)
        paths.append(f"images/{filename}")
    return paths


def save_topic_picture(
    slide,
    images_dir: Path,
    *,
    rank: int = 0,
    filename: str = "01.jpg",
    prefer_largest: bool = True,
) -> str:
    """Save one picture from slide by rank; returns slides.json image path."""
    pics = collect_pictures_ordered(slide, by_area=prefer_largest and rank == 0)
    if not pics:
        return ""
    shape = pics[min(rank, len(pics) - 1)]
    save_picture(shape, images_dir / filename)
    return f"images/{filename}"


def _copy_intro_image(src: Path, dest: Path) -> bool:
    if not src.exists():
        return False
    dest.parent.mkdir(parents=True, exist_ok=True)
    if src.suffix.lower() in (".jpg", ".jpeg"):
        shutil.copy(src, dest)
    else:
        img = Image.open(src)
        if img.mode in ("RGBA", "P"):
            img = img.convert("RGB")
        img.save(dest, "JPEG", quality=90)
    return True


def build_intro(
    prs,
    out: Path,
    *,
    ecological_image: Path | None = None,
    map_image: Path | None = None,
) -> str:
    topic_id = "sub_intro"
    topic_dir = out / topic_id
    shutil.rmtree(topic_dir, ignore_errors=True)
    images_dir = topic_dir / "images"
    images_dir.mkdir(parents=True, exist_ok=True)

    eco_src = ecological_image or DEFAULT_INTRO_ECOLOGICAL
    map_src = map_image or DEFAULT_INTRO_MAP

    s2 = prs.slides[1]
    t2 = slide_plain_text(s2)
    slide1 = {
        "image": "",
        "title": t2[0] if t2 else "Plant Diversity in Zambia",
        "body": t2[1] if len(t2) > 1 else "",
    }

    s3 = prs.slides[2]
    t3 = slide_plain_text(s3)
    ecological_body = t3[1] if len(t3) > 1 else (t3[0] if t3 else "")
    slide2_image = ""
    if _copy_intro_image(eco_src, images_dir / "02.jpg"):
        slide2_image = "images/02.jpg"
    slide2 = {
        "image": slide2_image,
        "title": INTRO_ECOLOGICAL_TITLE,
        "body": ecological_body,
    }

    hero_rel = ""
    if _copy_intro_image(map_src, images_dir / "03.jpg"):
        hero_rel = "images/03.jpg"
    slide3 = {
        "image": hero_rel,
        "title": "",
        "body": "",
        "layout": "imageHero",
    }

    write_topic(
        topic_dir,
        topic_id=topic_id,
        title="Introduction to Zambian Flora",
        intro="",
        slides=[slide1, slide2, slide3],
    )
    return topic_id


def build_provinces(prs, out: Path) -> tuple[str, list[str]]:
    hub_id = "sub_provinces_hub"
    s6 = prs.slides[5]
    intro_parts = slide_plain_text(s6)
    intro = "\n\n".join(intro_parts)

    child_ids = [cid for _, cid, _ in PROVINCES]
    write_topic(
        out / hub_id,
        topic_id=hub_id,
        title="Unique Plants by Province",
        intro=intro,
        kind="hub",
        children=child_ids,
        slides=[],
    )

    for slide_no, child_id, name in PROVINCES:
        topic_dir = out / child_id
        shutil.rmtree(topic_dir, ignore_errors=True)
        slides = extract_province_slide(prs.slides[slide_no - 1], topic_dir)
        write_topic(
            topic_dir,
            topic_id=child_id,
            title=name,
            parent_id=hub_id,
            slides=slides,
        )
    return hub_id, child_ids


def build_importance(prs, out: Path) -> str:
    hub_id = "sub_importance_hub"
    combined = []
    for n in (18, 19, 20, 21):
        combined.extend(slide_plain_text(prs.slides[n - 1]))
    full = "\n\n".join(combined)
    intro = ""
    if combined:
        intro = combined[1] if combined[0].upper().startswith("IMPORTANCE") else combined[0]
    items = split_numbered_items(full)
    child_ids: list[str] = []
    for slide_no in (18, 19, 20, 21):
        slide = prs.slides[slide_no - 1]
        slide_items = split_numbered_items("\n\n".join(slide_plain_text(slide)))
        slide_pics = collect_pictures_ordered(slide)
        for item_idx, (title, body) in enumerate(slide_items):
            child_id = f"sub_imp_{slug(title)}"
            if child_id in child_ids:
                continue
            child_ids.append(child_id)
            topic_dir = out / child_id
            shutil.rmtree(topic_dir, ignore_errors=True)
            images_dir = topic_dir / "images"
            images_dir.mkdir(parents=True, exist_ok=True)
            img_rel = ""
            if slide_pics:
                pic = slide_pics[min(item_idx, len(slide_pics) - 1)]
                save_picture(pic, images_dir / "01.jpg")
                img_rel = "images/01.jpg"
            write_topic(
                topic_dir,
                topic_id=child_id,
                title=title,
                parent_id=hub_id,
                slides=[
                    {
                        "image": img_rel,
                        "title": title,
                        "body": body,
                    }
                ],
            )
    if not items and not child_ids:
        pass

    write_topic(
        out / hub_id,
        topic_id=hub_id,
        title="Importance of Plant Life",
        intro=intro,
        kind="hub",
        children=child_ids,
        slides=[],
    )
    return hub_id


def _threat_from_text(raw: str) -> tuple[str, str]:
    title = raw.split(":")[0].strip()
    body = raw.split(":", 1)[1].strip() if ":" in raw else raw
    return title, body


def _write_threat_child(
    out: Path,
    hub_id: str,
    child_ids: list[str],
    title: str,
    body: str,
    slide,
    *,
    picture_rank: int = 0,
) -> None:
    child_id = f"sub_thr_{slug(title)}"
    if child_id in child_ids:
        return
    child_ids.append(child_id)
    topic_dir = out / child_id
    shutil.rmtree(topic_dir, ignore_errors=True)
    images_dir = topic_dir / "images"
    images_dir.mkdir(parents=True, exist_ok=True)
    img_rel = save_topic_picture(slide, images_dir, rank=picture_rank)
    write_topic(
        topic_dir,
        topic_id=child_id,
        title=title,
        parent_id=hub_id,
        slides=[
            {
                "image": img_rel,
                "title": title,
                "body": body,
            }
        ],
    )


def build_threats(prs, out: Path) -> str:
    hub_id = "sub_threats_hub"
    s23 = prs.slides[22]
    parts = slide_plain_text(s23)
    intro_lines = [p for p in parts if not re.match(r"^\d+\.", p.strip())]
    intro = "\n\n".join(intro_lines)
    child_ids: list[str] = []

    for slide_no in range(23, 31):
        slide = prs.slides[slide_no - 1]
        texts = slide_plain_text(slide)
        if not texts or is_curator_note(texts[0]):
            continue
        if slide_no == 23:
            for title, body in split_numbered_items("\n\n".join(texts)):
                _write_threat_child(out, hub_id, child_ids, title, body, slide)
            continue
        if slide_no == 30 and len(texts) > 1:
            item_idx = 0
            for raw in texts:
                if re.match(r"^\d+\.", raw.strip()):
                    title, body = _threat_from_text(raw)
                    _write_threat_child(
                        out,
                        hub_id,
                        child_ids,
                        title,
                        body,
                        slide,
                        picture_rank=item_idx,
                    )
                    item_idx += 1
            continue
        raw = texts[0]
        if re.match(r"^\d+\.", raw.strip()) and ":" in raw:
            title, body = _threat_from_text(raw)
        else:
            title = raw.split(":")[0].strip()
            body = "\n\n".join(texts[1:]) if len(texts) > 1 else (
                raw.split(":", 1)[1].strip() if ":" in raw else raw
            )
        _write_threat_child(out, hub_id, child_ids, title, body, slide)

    write_topic(
        out / hub_id,
        topic_id=hub_id,
        title="Threats to Plant Life",
        intro=intro,
        kind="hub",
        children=child_ids,
        slides=[],
    )
    return hub_id


def build_conservation(prs, out: Path) -> str:
    hub_id = "sub_conservation_hub"
    s32 = prs.slides[31]
    intro = "\n\n".join(slide_plain_text(s32))
    child_ids: list[str] = []
    for slide_no in (37, 38, 39):
        slide = prs.slides[slide_no - 1]
        text = "\n\n".join(slide_plain_text(slide))
        slide_pics = collect_pictures_ordered(slide)
        for block_idx, (title, body) in enumerate(split_conservation_blocks(text)):
            child_id = f"sub_con_{slug(title)}"
            child_ids.append(child_id)
            topic_dir = out / child_id
            shutil.rmtree(topic_dir, ignore_errors=True)
            images_dir = topic_dir / "images"
            images_dir.mkdir(parents=True, exist_ok=True)
            img_rel = ""
            if slide_pics:
                pic = slide_pics[min(block_idx, len(slide_pics) - 1)]
                save_picture(pic, images_dir / "01.jpg")
                img_rel = "images/01.jpg"
            write_topic(
                topic_dir,
                topic_id=child_id,
                title=title,
                parent_id=hub_id,
                slides=[
                    {
                        "image": img_rel,
                        "title": title,
                        "body": body,
                    }
                ],
            )

    write_topic(
        out / hub_id,
        topic_id=hub_id,
        title="Conservation Measures",
        intro=intro,
        kind="hub",
        children=child_ids,
        slides=[],
    )
    return hub_id


def build_protected(prs, out: Path) -> str:
    hub_id = "sub_protected_hub"
    intro = (
        "Zambia's protected areas system includes forest reserves, national parks, "
        "game management areas, and other designated sites."
    )
    child_ids: list[str] = []
    for slide_no, child_id, short_title in PROTECTED:
        slide = prs.slides[slide_no - 1]
        texts = [t for t in slide_plain_text(slide) if t.upper() != "PROTECTED AREAS"]
        title = short_title
        body = ""
        if texts:
            block = texts[0]
            if "\n" in block:
                lines = block.split("\n", 1)
                title = lines[0].strip() or short_title
                body = lines[1].strip()
            else:
                title = block.strip() or short_title
            if len(texts) > 1:
                extra = "\n\n".join(texts[1:])
                body = f"{body}\n\n{extra}".strip() if body else extra
        topic_dir = out / child_id
        shutil.rmtree(topic_dir, ignore_errors=True)
        images_dir = topic_dir / "images"
        images_dir.mkdir(parents=True, exist_ok=True)
        img_paths = extract_slide_images(slide, images_dir)
        write_topic(
            topic_dir,
            topic_id=child_id,
            title=short_title,
            parent_id=hub_id,
            slides=[
                {
                    "image": img_paths[0] if img_paths else "",
                    "title": title,
                    "body": body,
                }
            ],
        )
        child_ids.append(child_id)

    write_topic(
        out / hub_id,
        topic_id=hub_id,
        title="Protected Areas",
        intro=intro,
        kind="hub",
        children=child_ids,
        slides=[],
    )
    return hub_id


def cleanup_old_topics(out: Path, keep_ids: set[str]) -> None:
    for path in out.iterdir():
        if not path.is_dir() or not path.name.startswith("sub_"):
            continue
        if path.name not in keep_ids:
            shutil.rmtree(path)


def pubspec_entries(out: Path) -> list[str]:
    lines = ["    - assets/content/plant_diversity/"]
    for topic in sorted(out.iterdir()):
        if topic.is_dir() and topic.name.startswith("sub_"):
            lines.append(f"    - assets/content/plant_diversity/{topic.name}/")
            if (topic / "images").is_dir():
                lines.append(
                    f"    - assets/content/plant_diversity/{topic.name}/images/"
                )
    return lines


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--pptx", required=True)
    ap.add_argument(
        "--intro-ecological",
        type=Path,
        default=DEFAULT_INTRO_ECOLOGICAL,
        help="Intro slide 2 image (Ecological Regions)",
    )
    ap.add_argument(
        "--intro-map",
        type=Path,
        default=DEFAULT_INTRO_MAP,
        help="Intro slide 3 full-bleed vegetation map (imageHero)",
    )
    ap.add_argument("--out", default="assets/content/plant_diversity")
    args = ap.parse_args()

    pptx = Path(args.pptx)
    ecological = Path(args.intro_ecological)
    intro_map = Path(args.intro_map)
    out = Path(args.out)
    if not pptx.exists():
        raise SystemExit(f"PPTX not found: {pptx}")
    if not ecological.exists():
        raise SystemExit(f"Intro ecological image not found: {ecological}")
    if not intro_map.exists():
        raise SystemExit(f"Intro map image not found: {intro_map}")

    prs = Presentation(str(pptx))
    out.mkdir(parents=True, exist_ok=True)

    top_ids: list[str] = []
    keep: set[str] = set()

    intro_id = build_intro(
        prs,
        out,
        ecological_image=ecological,
        map_image=intro_map,
    )
    top_ids.append(intro_id)
    keep.add(intro_id)

    hub, children = build_provinces(prs, out)
    top_ids.append(hub)
    keep.update([hub, *children])

    imp = build_importance(prs, out)
    top_ids.append(imp)
    keep.add(imp)
    for p in (out / imp).parent.glob("sub_imp_*"):
        keep.add(p.name)

    thr = build_threats(prs, out)
    top_ids.append(thr)
    keep.add(thr)
    for p in out.glob("sub_thr_*"):
        keep.add(p.name)

    con = build_conservation(prs, out)
    top_ids.append(con)
    keep.add(con)
    for p in out.glob("sub_con_*"):
        keep.add(p.name)

    prot = build_protected(prs, out)
    top_ids.append(prot)
    keep.add(prot)
    for p in out.glob("sub_prot_*"):
        keep.add(p.name)

    cleanup_old_topics(out, keep)

    section = {
        "id": SECTION_ID,
        "title": "Plant Diversity",
        "intro": "",
        "video": "video.mp4",
        "poster": "poster.jpg",
        "accent": ACCENT,
        "subTopics": top_ids,
    }
    (out / "section.json").write_text(json.dumps(section, indent=2) + "\n")

    # Poster from intro first image if any
    poster_src = out / "sub_intro" / "images" / "03.jpg"
    if poster_src.exists():
        shutil.copy(poster_src, out / "poster.jpg")

    print("Built plant_diversity with top-level topics:")
    for tid in top_ids:
        print(" ", tid)
    print("\nPubspec entries (replace plant_diversity block in pubspec.yaml):")
    for line in pubspec_entries(out):
        print(line)


if __name__ == "__main__":
    main()
