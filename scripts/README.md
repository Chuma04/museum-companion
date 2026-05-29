# Content extraction

This is a **one-time build-time** script. It does NOT run on the tablet.

## Run

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r scripts/requirements.txt

python scripts/extract_content.py \
  --source "/Users/chumamhango/Documents/Mosi-oa-tunia-presentations" \
  --videos "/Users/chumamhango/Documents/Mosi-oa-tunia-presentations/drive-download-20260515T120307Z-3-001" \
  --out assets/content
```

After running:
1. The result is a **rough draft** — one sub-topic per slide. You must regroup slides into meaningful sub-topics by editing `section.json`'s `subTopics` array and moving/merging the per-slide folders.
2. Hand-edit `topic.json` titles, `slides.json` body text (slide bullets read poorly verbatim).
3. Commit the cleaned `assets/content/` tree as the source of truth. Re-running the script clobbers your edits.

## Section-specific rebuild scripts

| Section | Script |
|---------|--------|
| Plant Diversity | `scripts/build_plant_diversity_from_pptx.py` |
| Entomology | `scripts/build_entomology_from_pptx.py` (extract + `curate_entomology.py`) |
| Snakes Gallery | `scripts/build_snakes_from_pptx.py` |

Example:

```bash
PYTHONPATH=scripts .venv/bin/python scripts/build_plant_diversity_from_pptx.py \
  --pptx "/path/Botany content with flowchart.pptx"

PYTHONPATH=scripts .venv/bin/python scripts/build_entomology_from_pptx.py \
  --pptx "/path/JICA Entomology content.pptx"

PYTHONPATH=scripts .venv/bin/python scripts/build_snakes_from_pptx.py \
  --pptx "/path/JICA snakes powerpoint.pptx"
```

Plant Diversity intro slides 2–3 use bundled images in
`assets/content/plant_diversity/intro_sources/` (ecological regions photo + vegetation map).

Each script prints updated `pubspec.yaml` asset lines when folders change.
