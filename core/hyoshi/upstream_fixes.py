"""Extra chart formats layered over the synced upstream modules.

``sync.sh`` keeps upstream unmodified, so the extra inputs are patched in at import time
instead. Adapted from SekaiPy (https://github.com/mochiijun-zip/SekaiPy, AGPL-3.0):

* more chart inputs (MikuMikuWorld projects, ``.pjsk``, ``.bdon``)
* the formats the converter can write

The UnityPy ``ObjectReader`` compatibility patch that SekaiPy also carries is intentionally
not here: this project keeps UnityPy unpinned and fixes ``encode.py`` in the build with
``core/tools/patch_upstream.py``.
"""

from __future__ import annotations

import charts

#: Formats rg-converters reads, told apart by extension (the extension is the format id).
RG_EXTS = (".mmws", ".ccmmws", ".unchmmws", ".pjsk", ".bdon")

#: rg-converters format id -> output extension, for the converter.
EXPORT_FORMATS = {
    "sus": ".sus",
    "usc": ".usc",
    "mmws": ".mmws",
    "ccmmws": ".ccmmws",
    "unchmmws": ".unchmmws",
    "next_sekai": ".json.gz",
    "chart_cyanvas": ".json.gz",
    "untitled_sekai": ".json.gz",
}

_applied = False


def apply() -> None:
    """Patch the upstream modules in place (idempotent)."""
    global _applied
    if _applied:
        return
    _applied = True

    original_format = charts.chart_format
    original_load = charts.load_score

    def chart_format(path: str):
        ext = charts.chart_ext(path)
        return ext[1:] if ext in RG_EXTS else original_format(path)

    def load_score(path: str, strict: bool = True):
        ext = charts.chart_ext(path)
        if ext not in RG_EXTS:
            return original_load(path, strict)
        import rg_converters.format

        return rg_converters.format.get(ext[1:]).load(path)

    charts.RG_EXTS = RG_EXTS
    charts.CHART_EXTS = tuple(dict.fromkeys((".sus", ".usc", *RG_EXTS, *charts.CHART_EXTS)))
    charts.CHART_TYPES_TEXT = (
        ".sus, .usc, .mmws, .ccmmws, .unchmmws, .pjsk, .bdon "
        "or Next SEKAI / Chart Cyanvas LevelData (.json, .json.gz, .nsld, .gz)"
    )
    charts.chart_format = chart_format
    charts.load_score = load_score
