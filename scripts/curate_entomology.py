#!/usr/bin/env python3
"""One-off curation: merge entomology sub-topics per plan."""

from __future__ import annotations

import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "assets/content/entomology"
TITLE = "Lepidoptera (Butterflies and Moths)"


def copy_images_into(target_dir: Path, source_dirs: list[Path]) -> list[str]:
    """Copy images from source_dirs into target (bytes read before target is cleared)."""
    collected: list[tuple[bytes, str]] = []
    for src_dir in source_dirs:
        src_images = src_dir / "images"
        if not src_images.exists():
            continue
        for img in sorted(src_images.iterdir()):
            if img.is_file():
                ext = img.suffix or ".jpg"
                collected.append((img.read_bytes(), ext))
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
    d = ROOT / topic_id
    (d / "topic.json").write_text(
        json.dumps({"id": topic_id, "title": title, "intro": intro}, indent=2) + "\n"
    )


def write_slides(topic_id: str, slides: list[dict]) -> None:
    (ROOT / topic_id / "slides.json").write_text(
        json.dumps({"slides": slides}, indent=2) + "\n"
    )


def image_slides(title: str, image_paths: list[str], body: str = "") -> list[dict]:
    return [{"image": p, "title": title, "body": body} for p in image_paths]


def main() -> None:
    # 1. Entomology Section — merge 01, 02, 03
    write_topic("sub_01_entomology_section_insects", "Entomology Section")
    write_slides(
        "sub_01_entomology_section_insects",
        [
            {
                "image": "images/01.jpg",
                "title": "Entomology Section",
                "body": "Entomology is a science that deals with study of insects. The Livingstone Museum Entomology section subscribes to Entomology that includes many forms of invertebrates. Invertebrates are animals that do not possess a backbone in their structure. Examples include insects, Arachnids, crustaceans and myriapods.",
            },
            {
                "image": "images/02.jpg",
                "title": "Entomology Section",
                "body": "Entomological studies are helpful in diverse fields, such as agriculture to increase pollinators and control pests.",
            },
            {
                "image": "images/03.jpg",
                "title": "Entomology Section",
                "body": "In medicine to combat disease vectors, domestic pest control, and even in forensic investigations.",
            },
        ],
    )
    imgs = ROOT / "sub_01_entomology_section_insects/images"
    imgs.mkdir(exist_ok=True)
    for i, src in enumerate(
        [
            ROOT / "sub_02_entomology_section/images/01.jpg",
            ROOT / "sub_03_entomology_section/images/01.jpg",
        ],
        start=2,
    ):
        if src.exists():
            shutil.copy2(src, imgs / f"{i:02d}.jpg")

    # 2. Lepidoptera — merge 05, 06, 07
    lep_dirs = [
        ROOT / "sub_05_lepidoptera_butterflies_and_mo",
        ROOT / "sub_06_lepidoptera_butterflies",
        ROOT / "sub_07_lepidoptera_butterflies",
    ]
    paths = copy_images_into(ROOT / "sub_05_lepidoptera_butterflies_and_mo", lep_dirs)
    intro_body = (
        "This order (group) of insects is comprised of butterflies and moths. "
        "Butterflies and moths are very similar except for a few features and "
        "characteristics such as antennae, wings, and general patterns of activity."
    )
    slides = []
    if paths:
        slides.append({"image": paths[0], "title": TITLE, "body": intro_body})
        slides.extend(
            {"image": p, "title": TITLE, "body": ""} for p in paths[1:]
        )
    else:
        slides.append({"image": "", "title": TITLE, "body": intro_body})
    write_topic("sub_05_lepidoptera_butterflies_and_mo", TITLE)
    write_slides("sub_05_lepidoptera_butterflies_and_mo", slides)

    # 3. Hymenoptera — merge 11, 12
    paths = copy_images_into(
        ROOT / "sub_11_hymenoptera_bees_wasps_and_ant",
        [
            ROOT / "sub_11_hymenoptera_bees_wasps_and_ant",
            ROOT / "sub_12_hymenoptera_bees_wasps_and_ant",
        ],
    )
    t = "Hymenoptera (Bees, Wasps and Ants)"
    write_topic("sub_11_hymenoptera_bees_wasps_and_ant", t)
    write_slides("sub_11_hymenoptera_bees_wasps_and_ant", image_slides(t, paths))

    # 4. Coleoptera — merge 13, 14
    paths = copy_images_into(
        ROOT / "sub_13_coleoptera_beetles",
        [ROOT / "sub_13_coleoptera_beetles", ROOT / "sub_14_coleoptera_beetles"],
    )
    t = "Coleoptera (Beetles)"
    write_topic("sub_13_coleoptera_beetles", t)
    write_slides("sub_13_coleoptera_beetles", image_slides(t, paths))

    # 5. Vector control — merge 20, 21
    write_topic("sub_20_vector_control_interventions", "Vector Control Interventions")
    write_slides(
        "sub_20_vector_control_interventions",
        [
            {
                "image": "images/01.jpg",
                "title": "Vector Control Interventions",
                "body": "Zambia's malaria control strategy encompasses several key interventions: Long-Lasting Insecticide-Treated Nets (LLINs): mass distribution of insecticide-treated nets is conducted every 3 years. Indoor Residual Spraying (IRS): this method is safe, free, and highly effective; a small amount of insecticide is sprayed on walls to kill malaria-carrying mosquitoes without posing a risk to human health.",
            },
            {
                "image": "images/02.jpg",
                "title": "Vector Control Interventions",
                "body": "Zambia's malaria control strategy encompasses several key interventions: Long-Lasting Insecticide-Treated Nets (LLINs): mass distribution of insecticide-treated nets is conducted every 3 years. Indoor Residual Spraying (IRS): this method is safe, free, and highly effective; a small amount of insecticide is sprayed on walls to kill malaria-carrying mosquitoes without posing a risk to human health.",
            },
            {
                "image": "images/03.jpg",
                "title": "Vector Control Interventions",
                "body": "Entomological surveillance: monitoring vector densities and insecticide resistance is crucial. Zambia employs a National Insecticide Resistance Management Plan to guide these efforts. Community Health Worker (CHW) engagement: CHWs play a vital role in case investigation, treatment, and community education. For instance, in Eastern Province, CHWs were trained to implement malaria case investigations, testing and treating all household members within a 140-meter radius of a confirmed case.",
            },
            {
                "image": "images/04.jpg",
                "title": "Vector Control Interventions",
                "body": "Entomological surveillance: monitoring vector densities and insecticide resistance is crucial. Zambia employs a National Insecticide Resistance Management Plan to guide these efforts. Community Health Worker (CHW) engagement: CHWs play a vital role in case investigation, treatment, and community education. For instance, in Eastern Province, CHWs were trained to implement malaria case investigations, testing and treating all household members within a 140-meter radius of a confirmed case.",
            },
        ],
    )
    vc_imgs = ROOT / "sub_20_vector_control_interventions/images"
    vc_imgs.mkdir(exist_ok=True)
    pairs = [
        (ROOT / "sub_20_vector_control_interventions/images/01.jpg", "01.jpg"),
        (ROOT / "sub_20_vector_control_interventions/images/02.jpg", "02.jpg"),
        (ROOT / "sub_21_vector_control_interventions/images/01.jpg", "03.jpg"),
        (ROOT / "sub_21_vector_control_interventions/images/02.jpg", "04.jpg"),
    ]
    for src, name in pairs:
        dest = vc_imgs / name
        if src.exists() and src.resolve() != dest.resolve():
            dest.write_bytes(src.read_bytes())

    # 6. Malaria case trends — merge 22, 23, 24
    paths = copy_images_into(
        ROOT / "sub_22_malaria_case_trends",
        [
            ROOT / "sub_22_malaria_case_trends",
            ROOT / "sub_23_malaria_case_trends",
            ROOT / "sub_24_malaria_case_trends",
        ],
    )
    body = (
        "Zambia experienced a concerning 37% increase in malaria cases from 8.1 million "
        "in 2022 to 11.1 million in 2023. This surge also led to a 19% rise in "
        "malaria-related deaths, from 1,343 in 2022 to 1,602 in 2023. Notably, 18% of "
        "these infections were in children under five years old, and 1% were in pregnant women."
    )
    t = "Malaria Case Trends"
    slides = []
    if paths:
        slides.append({"image": paths[0], "title": t, "body": body})
        slides.extend({"image": p, "title": t, "body": ""} for p in paths[1:])
    else:
        slides.append({"image": "", "title": t, "body": body})
    write_topic("sub_22_malaria_case_trends", t)
    write_slides("sub_22_malaria_case_trends", slides)

    # 7. Fix remaining titles
    fixes = {
        "sub_04_insects_of_zambia": ("Insects of Zambia", None),
        "sub_08_orthoptera_crickets_and_grassh": (
            "Orthoptera (Crickets and Grasshoppers)",
            "This group comprises the grasshoppers and crickets.",
        ),
        "sub_09_odonata_dragonflies": ("Odonata (Dragonflies)", None),
        "sub_10_hemiptera_the_true_bugs": ("Hemiptera (The True Bugs)", None),
        "sub_15_mantodea_praying_mantises": ("Mantodea (Praying Mantises)", None),
        "sub_16_neuroptera_lacewings": ("Neuroptera (Lacewings)", None),
        "sub_17_diptera_the_flies": (
            "Diptera (The Flies)",
            "Flies are distinguished from wasps, bees or ants by possessing 2 wings. "
            "The greatest challenge caused by flies in Zambia is their involvement in "
            "disease transmission. An example of disease-vectoring flies of medical "
            "importance is the mosquitoes that vector malaria.",
        ),
        "sub_18_flies_mosquitoes_and_malaria_d": (
            "Mosquitoes and Malaria",
            "Malaria is a parasitic disease that is transmitted between humans through "
            "the bite of the female Anopheles mosquito. While there are four types of "
            "parasites that can cause malaria in humans, Plasmodium falciparum is by "
            "far the most deadly and common, particularly in Zambia and throughout "
            "sub-Saharan Africa.",
        ),
        "sub_19_malaria_vectors_in_zambia": (
            "Malaria Vectors in Zambia",
            "Zambia's primary malaria vectors are Anopheles funestus, Anopheles gambiae, "
            "and Anopheles arabiensis. An. funestus is the most abundant and widely "
            "distributed malaria vector in the country, thriving during the dry season. "
            "An. gambiae, considered the most efficient malaria vector, predominantly "
            "thrives in the wet season. An. arabiensis, a more zoophilic mosquito, is "
            "the main malaria vector in the southern regions and a secondary vector in "
            "the eastern parts of the country.",
        ),
        "sub_25_zambia_s_efforts_to_combat_mal": (
            "Zambia's Efforts to Combat Malaria",
            "Zambia's efforts to combat malaria are multi-targeted, involving vector "
            "control, surveillance, and community engagement. However, the recent rise "
            "in malaria cases indicates that challenges persist, particularly concerning "
            "outdoor transmission and insecticide resistance. Ongoing adaptation and "
            "innovation in malaria control strategies are essential to reduce the disease "
            "burden and protect vulnerable populations.",
        ),
    }
    for tid, (title, body_override) in fixes.items():
        write_topic(tid, title)
        slides_path = ROOT / tid / "slides.json"
        data = json.loads(slides_path.read_text())
        for i, slide in enumerate(data["slides"]):
            slide["title"] = title
            if body_override and i == 0:
                slide["body"] = body_override
        slides_path.write_text(json.dumps(data, indent=2) + "\n")

    # section.json
    section = {
        "id": "entomology",
        "title": "Entomology",
        "intro": "",
        "video": "video.mp4",
        "poster": "poster.jpg",
        "accent": "#C8581F",
        "subTopics": [
            "sub_01_entomology_section_insects",
            "sub_04_insects_of_zambia",
            "sub_05_lepidoptera_butterflies_and_mo",
            "sub_08_orthoptera_crickets_and_grassh",
            "sub_09_odonata_dragonflies",
            "sub_10_hemiptera_the_true_bugs",
            "sub_11_hymenoptera_bees_wasps_and_ant",
            "sub_13_coleoptera_beetles",
            "sub_15_mantodea_praying_mantises",
            "sub_16_neuroptera_lacewings",
            "sub_17_diptera_the_flies",
            "sub_18_flies_mosquitoes_and_malaria_d",
            "sub_19_malaria_vectors_in_zambia",
            "sub_20_vector_control_interventions",
            "sub_22_malaria_case_trends",
            "sub_25_zambia_s_efforts_to_combat_mal",
        ],
    }
    (ROOT / "section.json").write_text(json.dumps(section, indent=2) + "\n")

    # Remove merged / orphan folders
    for name in [
        "sub_02_entomology_section",
        "sub_03_entomology_section",
        "sub_06_lepidoptera_butterflies",
        "sub_07_lepidoptera_butterflies",
        "sub_12_hymenoptera_bees_wasps_and_ant",
        "sub_14_coleoptera_beetles",
        "sub_21_vector_control_interventions",
        "sub_23_malaria_case_trends",
        "sub_24_malaria_case_trends",
        "sub_beetles",
    ]:
        p = ROOT / name
        if p.exists():
            shutil.rmtree(p)

    print("Entomology curation done.")


if __name__ == "__main__":
    main()
