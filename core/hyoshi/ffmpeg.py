"""The one place that knows *how* FFmpeg is found and invoked.

Desktop and Android use :class:`SubprocessRunner`. iOS cannot spawn child
processes, so when it leaves the backlog a PyAV-backed runner can be dropped
in with :func:`set_runner` without touching the bridge or any UI.
"""

from __future__ import annotations

import os
import shutil
import subprocess
from typing import Protocol, Sequence


class FfmpegRunner(Protocol):
    """Minimal contract shared by every implementation."""

    def run(self, args: Sequence[str]) -> subprocess.CompletedProcess[str]: ...


class SubprocessRunner:
    """Shell out to an FFmpeg binary (the desktop and Android path)."""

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


def find_ffmpeg() -> str | None:
    """Locate an FFmpeg binary on a desktop install.

    Order: ``HYOSHI_FFMPEG``; the binary shipped inside the ``imageio-ffmpeg`` wheel (that is
    what the desktop bundle contains); then ``ffmpeg`` on ``PATH``. Android never gets here:
    the host passes the packaged binary to ``init`` explicitly.
    """
    override = os.environ.get("HYOSHI_FFMPEG")
    if override:
        return override if os.path.isfile(override) else None
    try:
        import imageio_ffmpeg

        exe = imageio_ffmpeg.get_ffmpeg_exe()
    except Exception:  # noqa: BLE001 - not installed, or no binary for this platform
        exe = None
    if exe and os.path.isfile(exe):
        if os.name != "nt" and not os.access(exe, os.X_OK):
            try:  # wheels installed by some tools lose the executable bit
                os.chmod(exe, os.stat(exe).st_mode | 0o111)
            except OSError:
                pass
        return exe
    return shutil.which("ffmpeg")
