"""Android transport: called from Kotlin through Chaquopy.

``HyoshiHost`` (see ``flutter/android_overlay/kotlin``) installs a ``java.util.function.Consumer``
with :func:`set_sink`, then passes each request line to :func:`handle` and returns the response
line to Dart. Progress events are pushed through the sink while a request runs.
"""

from __future__ import annotations

import json

from .bridge import Bridge
from .service import Service

_sink = None


def _emit(event: dict) -> None:
    if _sink is not None:
        _sink.accept(json.dumps(event))


_bridge = Bridge(Service(), on_event=_emit)


def set_sink(sink) -> None:
    global _sink
    _sink = sink


def handle(line: str) -> str:
    return _bridge.handle(line)
