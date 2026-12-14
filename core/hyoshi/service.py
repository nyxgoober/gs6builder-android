"""The methods a UI may call, with the host-specific parts (working directories, ffmpeg
discovery, iOS bundles) decided here instead of in every UI.

Everything takes and returns JSON-able values, so :class:`hyoshi.bridge.Bridge` can expose
this object over any transport. ``gs6_api`` stays a plain function library; this class owns
the state it should not (where scratch files go).

Methods the UI calls, in the order a session uses them:

``init`` → ``new_project`` / ``new_uuid`` → ``check_chart`` → ``build_zip`` /
``compile_chart``; ``convert_chart`` converts a single chart; ``import_zip`` /
``import_level`` fill a project from elsewhere.

Output files are written to a scratch directory (``outputs``). Moving them to the folder the
user chose is the host's job, because only the host can write there (Android's
storage framework, for example).
"""

from __future__ import annotations

import json
import os
import shutil
import sys
from typing import Any, Callable

from . import _paths
from .ffmpeg import SubprocessRunner, find_ffmpeg, set_runner

_paths.ensure()

import gs6_api as api  # noqa: E402 - needs the paths above

from . import upstream_fixes  # noqa: E402

upstream_fixes.apply()

Log = Callable[[str], None]


def default_data_dir() -> str:
    """Per-user scratch location for hosts that do not pick one (desktop)."""
    override = os.environ.get("HYOSHI_DATA_DIR")
    if override:
        return override
    if sys.platform == "win32":
        base = os.environ.get("LOCALAPPDATA") or os.path.expanduser("~")
        return os.path.join(base, "Hyoshi")
    if sys.platform == "darwin":
        return os.path.expanduser("~/Library/Application Support/Hyoshi")
    base = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    return os.path.join(base, "hyoshi")


def _as_project(project: Any) -> dict:
    """UIs send the project as an object; older callers sent it as JSON text."""
    return json.loads(project) if isinstance(project, str) else project


class Service:
    def __init__(self) -> None:
        self.project_dir = ""
        self.out_dir = ""
        self._ready = False

    # ------------------------------------------------------------------ setup
    def init(self, ffmpeg: str = "", bases: str = "", data_dir: str = "") -> dict:
        """Point the core at ffmpeg, the base bundles and a scratch directory.

        Every argument is optional on desktop: ffmpeg is looked up (see
        :func:`hyoshi.ffmpeg.find_ffmpeg`), the bases default to ``upstream/bases`` next to
        the core, and the scratch directory to the per-user data directory. Android passes
        all three.
        """
        ffmpeg_path = ffmpeg or find_ffmpeg()
        if not ffmpeg_path or not os.path.isfile(ffmpeg_path):
            raise RuntimeError(
                "ffmpeg was not found. The desktop build bundles it (imageio-ffmpeg); "
                "when running from source, install ffmpeg or set HYOSHI_FFMPEG."
            )
        bases_path = bases or os.environ.get("HYOSHI_BASES") or api.deps.BASES
        data = data_dir or default_data_dir()
        self.project_dir = os.path.join(data, "project")
        self.out_dir = os.path.join(data, "out")
        shutil.rmtree(self.out_dir, ignore_errors=True)
        os.makedirs(self.project_dir, exist_ok=True)
        os.makedirs(self.out_dir, exist_ok=True)
        api.init(ffmpeg_path, bases_path)
        set_runner(SubprocessRunner(ffmpeg_path))
        self._ready = True
        return {
            "ffmpeg": ffmpeg_path,
            "bases": bases_path,
            "data_dir": data,
            "python": sys.version.split()[0],
        }

    def _need_init(self) -> None:
        if not self._ready:
            raise RuntimeError("the Python core has not been initialised (call init first)")

    def versions(self) -> dict:
        """Python and bundled component versions, for the about screen."""
        import importlib.metadata as md

        comps = {}
        for name in (
            "UnityPy", "tpk_ar", "rg-converters", "cricodecs", "Pillow", "texture2ddecoder",
            "etcpak", "astc-encoder-py", "lz4", "brotli", "imageio-ffmpeg",
        ):
            try:
                comps[name] = md.version(name)
            except Exception:  # noqa: BLE001
                comps[name] = "not installed"
        return {"python": sys.version.split()[0], "components": comps}

    # --------------------------------------------------------------- projects
    def new_project(self) -> dict:
        return api.new_project()

    def new_uuid(self) -> dict:
        return {"id": api.gen_double_uuid()}

    def check_chart(self, path: str, lenient: bool = False) -> dict:
        self._need_init()
        return api.check_chart(path, bool(lenient))

    def convert_chart(self, path: str, format_id: str, lenient: bool = False) -> dict:
        """Convert one chart. ``{'status': 'ok', 'path'}``, or as :meth:`check_chart` fails."""
        self._need_init()
        ext = upstream_fixes.EXPORT_FORMATS.get(format_id)
        if ext is None:
            raise ValueError(f"unknown output format: {format_id}")
        res = api.check_chart(path, bool(lenient))
        if res["status"] != "ok":
            return res
        name = os.path.basename(path)
        stem = name[: -len(api.charts.chart_ext(path))] or "chart"
        dst = os.path.join(self.out_dir, stem + ext)
        api.export_chart(path, format_id, dst, bool(lenient))
        return {"status": "ok", "path": dst}

    # ---------------------------------------------------------------- outputs
    def build_zip(self, project: Any) -> dict:
        """The editable project ``.zip``. ``{'errors': [...]}`` or ``{'errors': [], 'path'}``."""
        self._need_init()
        return api.build_zip(_as_project(project), self.out_dir)

    def compile_chart(self, project: Any, log: Log = print) -> dict:
        """The ``.chart.gs6`` bundles (Android and iOS, as the Android app always did)."""
        self._need_init()
        return api.compile_chart(_as_project(project), self.out_dir, log=log, include_ios=True)

    # ---------------------------------------------------------------- imports
    def import_zip(self, zip_path: str) -> dict:
        self._need_init()
        return api.import_zip(zip_path, os.path.join(self.project_dir, "imported"))

    def import_level(self, site: str, url: str, log: Log = print) -> dict:
        self._need_init()
        return api.import_level(site, url, self.project_dir, log=log)
