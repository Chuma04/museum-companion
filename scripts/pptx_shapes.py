"""Shared python-pptx shape walking helpers."""

from __future__ import annotations

from pptx.enum.shapes import MSO_SHAPE_TYPE


def _is_picture_shape(shape) -> bool:
    if shape.shape_type == MSO_SHAPE_TYPE.PICTURE:
        return True
    # Picture-filled placeholders (common on slides 7+) report as PICTURE but
    # guard in case a future pptx variant exposes `.image` differently.
    try:
        _ = shape.image
        return shape.shape_type != MSO_SHAPE_TYPE.GROUP
    except (AttributeError, ValueError):
        return False


def walk_shapes(shapes, *, on_group=None, on_picture=None, on_text=None):
    """Depth-first walk of slide shapes, including groups."""
    for shape in shapes:
        if shape.shape_type == MSO_SHAPE_TYPE.GROUP:
            if on_group:
                on_group(shape)
            walk_shapes(
                shape.shapes,
                on_group=on_group,
                on_picture=on_picture,
                on_text=on_text,
            )
        elif _is_picture_shape(shape):
            if on_picture:
                on_picture(shape)
        elif getattr(shape, "has_text_frame", False) and shape.has_text_frame:
            text = shape.text_frame.text.strip()
            if text and on_text:
                on_text(shape, text)


def collect_group_blocks(slide) -> list[tuple[list[str], list]]:
    """Returns [(texts, picture_shapes), ...] for each top-level group on a slide."""
    blocks: list[tuple[list[str], list]] = []

    def texts_and_pics(group_shape):
        texts: list[str] = []
        pics: list = []

        def on_picture(sh):
            pics.append(sh)

        def on_text(_sh, text):
            texts.append(text)

        walk_shapes(group_shape.shapes, on_picture=on_picture, on_text=on_text)
        return texts, pics

    for shape in slide.shapes:
        if shape.shape_type == MSO_SHAPE_TYPE.GROUP:
            blocks.append(texts_and_pics(shape))
    return blocks


def slide_plain_text(slide) -> list[str]:
    parts: list[str] = []

    def on_text(_sh, text):
        parts.append(text)

    walk_shapes(slide.shapes, on_text=on_text)
    return parts
