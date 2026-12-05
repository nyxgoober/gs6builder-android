"""Transport-agnostic JSON-lines RPC for the Hyoshi core.

A request is one JSON object per line::

    {"id": 7, "method": "build_zip", "params": ["<project json>", "<out dir>"]}

The handler returns one JSON object per line::

    {"id": 7, "result": ...}
    {"id": 7, "progress": "Packing ACB audio…"}
    {"id": 7, "error": {"type": "ValueError", "message": "..."}}

Progress events go through ``on_event`` rather than being written directly,
so the same Bridge works over stdio, a Dart FFI channel, a local socket, or a
test harness. Methods whose signature has a ``log`` parameter (for example
``compile_chart`` and ``import_level``) receive a callable that emits those
progress events.
"""

from __future__ import annotations

import inspect
import json
from typing import Any, Callable

EventSink = Callable[[dict[str, Any]], None]


class Bridge:
    """Dispatch JSON-RPC requests to a headless API module."""

    def __init__(self, api: Any, on_event: EventSink | None = None) -> None:
        self._api = api
        self._on_event = on_event or (lambda _event: None)
        self._current_id: Any = None

    def _emit(self, message: str) -> None:
        self._on_event({"id": self._current_id, "progress": str(message)})

    def handle(self, line: str) -> str:
        """Handle one request line and return one response line."""
        request = json.loads(line)
        self._current_id = request.get("id")
        try:
            method = request["method"]
            function = getattr(self._api, method)
            args = list(request.get("params") or [])
            kwargs = dict(request.get("kwargs") or {})
            if "log" in inspect.signature(function).parameters:
                kwargs["log"] = self._emit
            result = function(*args, **kwargs)
            return json.dumps({"id": self._current_id, "result": result})
        except Exception as exc:  # noqa: BLE001 - errors cross the bridge as data
            return json.dumps(
                {
                    "id": self._current_id,
                    "error": {"type": type(exc).__name__, "message": str(exc)},
                }
            )
