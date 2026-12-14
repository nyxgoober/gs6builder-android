"""Desktop transport: the JSON-lines protocol over stdin/stdout.

The Flutter desktop app starts ``python -m hyoshi`` and talks to it through this loop.
Requests are handled one at a time, in order; progress events are written as they happen.
"""

from __future__ import annotations

import json
import sys
import threading
from typing import IO, Any

from .bridge import Bridge


def serve(stdin: IO[str], stdout: IO[str], api: Any) -> None:
    """Answer requests from ``stdin`` until it closes."""
    lock = threading.Lock()

    def write(line: str) -> None:
        with lock:
            stdout.write(line + "\n")
            stdout.flush()

    bridge = Bridge(api, on_event=lambda event: write(json.dumps(event)))
    for raw in stdin:
        line = raw.strip()
        if line:
            write(bridge.handle(line))


def main() -> None:
    from . import _paths

    _paths.ensure()
    # stdout carries the protocol, so a stray print() inside any library must not reach it.
    protocol = sys.stdout
    sys.stdout = sys.stderr
    # Pipes default to the locale code page on Windows; the protocol is UTF-8.
    sys.stdin.reconfigure(encoding="utf-8")
    protocol.reconfigure(encoding="utf-8", newline="\n")
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")

    from .service import Service

    serve(sys.stdin, protocol, Service())
