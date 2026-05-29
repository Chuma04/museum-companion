#!/usr/bin/env python3
"""One-off curation: normalize plant_diversity sub-topics per plan."""

from __future__ import annotations

import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "assets/content/plant_diversity"


def copy_images_into(target_dir: Path, source_dirs: list[Path]) -> list[str]:
    collected: list[tuple[bytes, str]] = []
    for src_dir in source_dirs:
        src_images = src_dir / "images"
        if not src_images.exists():
            continue
        for img in sorted(src_images.iterdir()):
            if img.is_file():
                collected.append((img.read_bytes(), img.suffix or ".jpg"))
    images_dir = target_dir / "images"
    images_dir.mkdir(parents=True, exist_ok=True)
    for old in images_dir.iterdir():
        if old.is_file():
            old.unlink()
    paths: list[str] = []
    for n, (blob, ext) in enumerate(collected, start=1):
        dest = images_dir / f"{n:02d}{ext}"
        dest.write_bytes(blob)
        paths.append(f"images/{dest.name}")
    return paths


def write_topic(topic_id: str, title: str, intro: str = "") -> None:
    (ROOT / topic_id / "topic.json").write_text(
        json.dumps({"id": topic_id, "title": title, "intro": intro}, indent=2) + "\n"
    )


def write_slides(topic_id: str, slides: list[dict]) -> None:
    (ROOT / topic_id / "slides.json").write_text(
        json.dumps({"slides": slides}, indent=2) + "\n"
    )


def load_slides(topic_id: str) -> list[dict]:
    return json.loads((ROOT / topic_id / "slides.json").read_text())["slides"]


def strip_number_prefix(title: str) -> str:
    t = re.sub(r"^\d+\.\s*", "", title).strip()
    return t.rstrip(" :").strip()


def title_case_province(name: str) -> str:
    return name.strip().title()


def merge_slides_from_dirs(
    title: str, source_dirs: list[Path], intro_body: str | None = None
) -> list[dict]:
    paths = copy_images_into(source_dirs[0], source_dirs)
    slides: list[dict] = []
    bodies: list[str] = []
    for d in source_dirs:
        for s in load_slides(d.name):
            b = (s.get("body") or "").strip()
            if b and b not in bodies:
                bodies.append(b)
    if paths:
        body0 = intro_body or (bodies[0] if bodies else "")
        slides.append({"image": paths[0], "title": title, "body": body0})
        extra_bodies = bodies[1:] if intro_body else bodies[1:]
        for i, p in enumerate(paths[1:], start=1):
            body = extra_bodies[i - 1] if i - 1 < len(extra_bodies) else ""
            slides.append({"image": p, "title": title, "body": body})
    else:
        slides.append({"image": "", "title": title, "body": intro_body or "\n\n".join(bodies)})
    return slides


def main() -> None:
    # Repurpose intro card
    write_topic("sub_01_slide_2_4_must_form_the_introd", "Introduction to Zambian Flora")
    write_slides(
        "sub_01_slide_2_4_must_form_the_introd",
        [
            {
                "image": "",
                "title": "Introduction to Zambian Flora",
                "body": "An overview of Zambia's rich plant diversity and the role of flora in the country's ecosystems and livelihoods.",
            }
        ],
    )

    write_topic("sub_02_plant_diversity_in_zambia", "Plant Diversity in Zambia")
    s = load_slides("sub_02_plant_diversity_in_zambia")
    s[0]["title"] = "Plant Diversity in Zambia"
    write_slides("sub_02_plant_diversity_in_zambia", s)

    # Vegetation types — short title, long body
    veg_body = (
        "Zambia's vegetation is dominated by the miombo, which is characterized by open "
        "woodland. The impact of wild fire and long history of human use, which influences "
        "the structure and distribution of vegetation, complicates the classification of "
        "woodland vegetation into easily definable groups. However, despite these difficulties, "
        "the main dry forests and woodlands found in Zambia can still be separated into "
        "Miombo, Kalahari, Mopane and Munga or Mixed woodlands. A significant area of dry "
        "evergreen forests is also found in the country. The map shows the distribution of "
        "the major vegetation regions of the country."
    )
    write_topic("sub_03_zambia_s_vegetation_is_dominat", "Vegetation Types")
    write_slides(
        "sub_03_zambia_s_vegetation_is_dominat",
        [{"image": "images/01.jpg", "title": "Vegetation Types", "body": veg_body}],
    )

    write_topic("sub_04_western_zambezian_grasslands", "Western Zambezian Grasslands")
    s = load_slides("sub_04_western_zambezian_grasslands")
    s[0]["title"] = "Western Zambezian Grasslands"
    write_slides("sub_04_western_zambezian_grasslands", s)

    # Unique plants overview — merge sub_05 editorial into sub_06
    overview = (
        "Zambia is home to a rich diversity of plant life estimated at around 3,788 species. "
        "This number includes trees, shrubs, herbaceous plants, sedges and lower plants. "
        "Zambia is highly dependent on the exploitation of biological resources for the livelihood "
        "of the majority of its people especially those living in rural areas. Its plant diversity "
        "is appreciated uniquely in its various provinces based on the plant species present there. "
        "From wild fruits, edible plants, medicinal plants, plants with construction properties, "
        "fuel wood, or serving as sources of livelihood, each province has something unique to offer."
    )
    write_topic("sub_06_zambia_is_home_to_a_rich_diver", "Unique Plants by Province")
    write_slides(
        "sub_06_zambia_is_home_to_a_rich_diver",
        [{"image": "", "title": "Unique Plants by Province", "body": overview}],
    )

    provinces = [
        ("sub_07_southern", "Southern"),
        ("sub_08_western", "Western"),
        ("sub_09_north_western", "North Western"),
        ("sub_10_luapula", "Luapula"),
        ("sub_11_northern", "Northern"),
        ("sub_12_muchinga", "Muchinga"),
        ("sub_13_eastern", "Eastern"),
        ("sub_14_central", "Central"),
        ("sub_15_copperbelt", "Copperbelt"),
        ("sub_16_lusaka", "Lusaka"),
    ]
    for tid, title in provinces:
        write_topic(tid, title)
        slides = load_slides(tid)
        for slide in slides:
            slide["title"] = title
        write_slides(tid, slides)

    # Importance — merge 18–21 into one multi-slide card
    imp_dirs = [
        ROOT / "sub_18_importance_of_plant_life",
        ROOT / "sub_19_4_soil_health_and_prevention_o",
        ROOT / "sub_20_8_cultural_and_recreational_im",
        ROOT / "sub_21_11_pollination_and_crop_produc",
    ]
    imp_title = "Importance of Plant Life"
    imp_slides: list[dict] = []
    img_n = 1
    for d in imp_dirs:
        slides = load_slides(d.name)
        topic = json.loads((d / "topic.json").read_text())
        short = strip_number_prefix(topic["title"]) if d.name != "sub_18_importance_of_plant_life" else imp_title
        for slide in slides:
            body = (slide.get("body") or "").strip()
            if not body and d.name != "sub_18_importance_of_plant_life":
                continue
            img_path = slide.get("image") or ""
            if img_path:
                src = d / img_path
                if src.exists():
                    dest_dir = ROOT / "sub_18_importance_of_plant_life/images"
                    dest_dir.mkdir(exist_ok=True)
                    ext = src.suffix or ".jpg"
                    dest = dest_dir / f"{img_n:02d}{ext}"
                    dest.write_bytes(src.read_bytes())
                    img_path = f"images/{dest.name}"
                    img_n += 1
            imp_slides.append(
                {
                    "image": img_path,
                    "title": short if d.name != "sub_18_importance_of_plant_life" else imp_title,
                    "body": body,
                }
            )
    write_topic("sub_18_importance_of_plant_life", imp_title)
    write_slides("sub_18_importance_of_plant_life", imp_slides)

    # Threats — merge 23–30
    threat_ids = [
        "sub_23_threats_to_plant_life",
        "sub_24_2_invasive_species",
        "sub_25_3_overharvesting_and_unsustain",
        "sub_26_4_fire_regimes",
        "sub_27_5_genetic_erosion",
        "sub_28_8_urbanization_and_infrastruct",
        "sub_29_land_degradation_and_soil_eros",
        "sub_30_6_climate_change",
    ]
    threat_dirs = [ROOT / tid for tid in threat_ids if (ROOT / tid).exists()]
    t_title = "Threats to Plant Life"
    threat_slides: list[dict] = []
    paths = copy_images_into(ROOT / "sub_23_threats_to_plant_life", threat_dirs)
    bodies: list[str] = []
    for d in threat_dirs:
        topic = json.loads((d / "topic.json").read_text())
        label = strip_number_prefix(topic["title"])
        for slide in load_slides(d.name):
            b = (slide.get("body") or "").strip()
            if b:
                bodies.append(f"{label}: {b}" if label.lower() != t_title.lower() else b)
    if paths:
        threat_slides.append({"image": paths[0], "title": t_title, "body": bodies[0] if bodies else ""})
        for i, p in enumerate(paths[1:], start=1):
            threat_slides.append(
                {"image": p, "title": t_title, "body": bodies[i] if i < len(bodies) else ""}
            )
    else:
        threat_slides.append({"image": "", "title": t_title, "body": "\n\n".join(bodies)})
    write_topic("sub_23_threats_to_plant_life", t_title)
    write_slides("sub_23_threats_to_plant_life", threat_slides)

    # Protected areas — merge 33–36
    prot_dirs = [
        ROOT / "sub_33_protected_areas",
        ROOT / "sub_34_protected_areas",
        ROOT / "sub_35_protected_areas",
        ROOT / "sub_36_protected_areas",
    ]
    p_title = "Protected Areas"
    write_topic("sub_33_protected_areas", p_title)
    write_slides("sub_33_protected_areas", merge_slides_from_dirs(p_title, prot_dirs))

    # Conservation — merge 32, 37, 38, 39
    cons_dirs = [
        ROOT / "sub_32_conservation_measures",
        ROOT / "sub_37_conservation_measures",
        ROOT / "sub_38_education_and_awareness_campai",
        ROOT / "sub_39_economic_incentives_and_altern",
    ]
    c_title = "Conservation Measures"
    write_topic("sub_32_conservation_measures", c_title)
    write_slides("sub_32_conservation_measures", merge_slides_from_dirs(c_title, cons_dirs))

    section = {
        "id": "plant_diversity",
        "title": "Plant Diversity",
        "intro": "",
        "video": "video.mp4",
        "poster": "poster.jpg",
        "accent": "#5A7A2F",
        "subTopics": [
            "sub_01_slide_2_4_must_form_the_introd",
            "sub_02_plant_diversity_in_zambia",
            "sub_03_zambia_s_vegetation_is_dominat",
            "sub_04_western_zambezian_grasslands",
            "sub_06_zambia_is_home_to_a_rich_diver",
            "sub_07_southern",
            "sub_08_western",
            "sub_09_north_western",
            "sub_10_luapula",
            "sub_11_northern",
            "sub_12_muchinga",
            "sub_13_eastern",
            "sub_14_central",
            "sub_15_copperbelt",
            "sub_16_lusaka",
            "sub_18_importance_of_plant_life",
            "sub_23_threats_to_plant_life",
            "sub_32_conservation_measures",
            "sub_33_protected_areas",
        ],
    }
    (ROOT / "section.json").write_text(json.dumps(section, indent=2) + "\n")

    for name in [
        "sub_05_slide_6_should_give_the_overvi",
        "sub_17_slide_18_21_another_tab_with_t",
        "sub_19_4_soil_health_and_prevention_o",
        "sub_20_8_cultural_and_recreational_im",
        "sub_21_11_pollination_and_crop_produc",
        "sub_22_slide_23_30_the_title_should_b",
        "sub_24_2_invasive_species",
        "sub_25_3_overharvesting_and_unsustain",
        "sub_26_4_fire_regimes",
        "sub_27_5_genetic_erosion",
        "sub_28_8_urbanization_and_infrastruct",
        "sub_29_land_degradation_and_soil_eros",
        "sub_30_6_climate_change",
        "sub_31_slide_23_30_the_title_should_b",
        "sub_34_protected_areas",
        "sub_35_protected_areas",
        "sub_36_protected_areas",
        "sub_37_conservation_measures",
        "sub_38_education_and_awareness_campai",
        "sub_39_economic_incentives_and_altern",
        "sub_40_my_expections_for_this_touch_s",
        "sub_41_untitled",
        "sub_42_untitled",
    ]:
        p = ROOT / name
        if p.exists():
            shutil.rmtree(p)

    print("Plant diversity curation done.")


if __name__ == "__main__":
    main()
