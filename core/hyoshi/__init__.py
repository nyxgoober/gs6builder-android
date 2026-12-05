"""Hyoshi's platform-independent core.

UIs (Flutter today, the legacy Android app, a CLI or tests) talk to the
headless API through :class:`hyoshi.bridge.Bridge`; none of them import
the upstream modules directly.
"""

from .bridge import Bridge
from .ffmpeg import FfmpegRunner, SubprocessRunner, get_runner, set_runner

__all__ = [
    "Bridge",
    "FfmpegRunner",
    "SubprocessRunner",
    "get_runner",
    "set_runner",
]
