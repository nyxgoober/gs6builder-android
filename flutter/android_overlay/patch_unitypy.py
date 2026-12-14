"""Removes UnityPy's ``fmod_toolkit`` requirement from the Android UnityPy wheel.

fmod_toolkit has no Android wheel and needs a proprietary runtime; the chart builder never
decodes FMOD audio, so ``core/shims/fmod_toolkit.py`` stands in. Without this edit Chaquopy's
pip would try (and fail) to install the real package.

Used by apply.py; also runnable on its own: ``python patch_unitypy.py <wheel folder>``.
"""

import glob
import os
import re
import shutil
import sys
import zipfile


def patch(folder: str) -> None:
    wheels = glob.glob(os.path.join(folder, "[uU]nity[pP]y-*.whl"))
    assert wheels, f"no UnityPy wheel in {folder}"
    for whl in wheels:
        tmp = whl + ".tmp"
        removed = 0
        with zipfile.ZipFile(whl) as zin, zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
            for item in zin.infolist():
                data = zin.read(item.filename)
                if item.filename.endswith(".dist-info/METADATA"):
                    lines = data.decode("utf-8").split("\n")
                    keep = [ln for ln in lines
                            if not re.match(r"Requires-Dist:\s*fmod[-_.]?toolkit", ln, re.I)]
                    removed = len(lines) - len(keep)
                    data = "\n".join(keep).encode("utf-8")
                zout.writestr(item, data)
        shutil.move(tmp, whl)
        print(f"{whl}: removed {removed} fmod_toolkit requirement(s)")
        assert removed, "no fmod_toolkit line found - UnityPy metadata changed?"


if __name__ == "__main__":
    patch(sys.argv[1] if len(sys.argv) > 1 else "wheels")
