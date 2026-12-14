"""Makes the synced upstream modules and the shims importable.

Upstream's ``charts.py`` / ``encode.py`` / ``deps.py`` / ``untitledcharts.py`` /
``ccarchive.py`` import each other as top-level modules, so they cannot live inside the
``hyoshi`` package. On desktop they sit in ``core/upstream/`` (filled by ``sync.sh``) and the
fmod stub in ``core/shims/``; on Android CI flattens everything into one source directory,
where none of this is needed.
"""

from __future__ import annotations

import os
import sys

#: The directory that holds the ``hyoshi`` package and ``gs6_api.py``.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def ensure() -> None:
    """Add ``core/``, ``core/upstream/`` and ``core/shims/`` to ``sys.path`` (idempotent)."""
    for path in (ROOT, os.path.join(ROOT, "upstream"), os.path.join(ROOT, "shims")):
        if os.path.isdir(path) and path not in sys.path:
            sys.path.append(path)
