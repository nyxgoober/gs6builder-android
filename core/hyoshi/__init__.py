"""Hyoshi's platform-independent core.

UIs (Flutter, a CLI or tests) talk to the headless API through
:class:`hyoshi.bridge.Bridge`; none of them import the upstream modules directly.
The methods they can call live in :class:`hyoshi.service.Service`.
"""

from .bridge import Bridge
from .ffmpeg import FfmpegRunner, SubprocessRunner, find_ffmpeg, get_runner, set_runner

__all__ = [
    "Bridge",
    "FfmpegRunner",
    "SubprocessRunner",
    "find_ffmpeg",
    "get_runner",
    "set_runner",
]
