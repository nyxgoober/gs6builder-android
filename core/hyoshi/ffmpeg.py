"""The one place that knows *how* FFmpeg is invoked.

Desktop and Android use :class:`SubprocessRunner`. iOS cannot spawn child
processes, so when it leaves the backlog a PyAV-backed runner can be dropped
in with :func:`set_runner` without touching the bridge or any UI.
"""

from __future__ import annotations

import subprocess
from typing import Protocol, Sequence


class FfmpegRunner(Protocol):
    """Minimal contract shared by every implementation."""

    def run(self, args: Sequence[str]) -> subprocess.CompletedProcess[str]: ...


class SubprocessRunner:
    """Shell out to an FFmpeg binary (the current desktop/Android path)."""

    def __init__(self, ffmpeg: str) -> None:
        self.ffmpeg = ffmpeg

    def run(self, args: Sequence[str]) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [self.ffmpeg, "-hide_banner", *args],
            capture_output=True,
            text=True,
        )


_runner: FfmpegRunner | None = None


def set_runner(runner: FfmpegRunner) -> None:
    """Install the runner used by the core (call once during init)."""
    global _runner
    _runner = runner


def get_runner() -> FfmpegRunner:
    if _runner is None:
        raise RuntimeError("FFmpeg runner is not configured; call set_runner()")
    return _runner
