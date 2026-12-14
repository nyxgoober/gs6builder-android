"""Stand-in for ``fmod_toolkit``.

UnityPy lists ``fmod_toolkit`` as a hard dependency, but it only needs it to decode FMOD
audio banks, which the chart builder never does. The real package pulls in a proprietary
FMOD runtime and has no Android wheel, so Hyoshi installs UnityPy without it (see
``flutter/android_overlay/patch_unitypy.py`` and ``requirements/desktop.txt``) and ships
this module instead, on every platform.
"""


def __getattr__(name):
    if name.startswith("__"):
        raise AttributeError(name)

    def _unavailable(*args, **kwargs):
        raise RuntimeError(f"fmod_toolkit.{name} is not available in Hyoshi")

    return _unavailable
