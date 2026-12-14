"""Transport-agnostic JSON-lines RPC for the Hyoshi core.

A request is one JSON object per line::

    {"id": 7, "method": "build_zip", "params": [{...project...}]}

The handler returns one JSON object per line::

    {"id": 7, "result": ...}
    {"id": 7, "progress": "Packing ACB audio…"}
    {"id": 7, "error": {"type": "ValueError", "message": "..."}}

Progress events go through ``on_event`` rather than being written directly,
so the same Bridge works over stdio (desktop), a Kotlin callback (Android), or a
test harness. Methods whose signature has a ``log`` parameter (for example
``compile_chart`` and ``import_level``) receive a callable that emits those
progress events.

Only public methods of the wrapped object can be called.
"""

from __future__ import annotations

import inspect
import json
from typing import Any, Callable

EventSink = Callable[[dict[str, Any]], None]


class Bridge:
    """Dispatch JSON-RPC requests to a headless API object."""

    def __init__(self, api: Any, on_event: EventSink | None = None) -> None:
        self._api = api
        self._on_event = on_event or (lambda _event: None)

    def handle(self, line: str) -> str:
        """Handle one request line and return one response line (never raises)."""
        request_id: Any = None
        try:
            request = json.loads(line)
            request_id = request.get("id")
            method = request["method"]
            if not isinstance(method, str) or method.startswith("_"):
                raise AttributeError(f"unknown method: {method!r}")
            function = getattr(self._api, method, None)
            if not callable(function):
                raise AttributeError(f"unknown method: {method!r}")
            args = list(request.get("params") or [])
            kwargs = dict(request.get("kwargs") or {})
            if "log" in inspect.signature(function).parameters:
                kwargs["log"] = lambda message: self._on_event(
                    {"id": request_id, "progress": str(message)}
                )
            result = function(*args, **kwargs)
            return json.dumps({"id": request_id, "result": result})
        except Exception as exc:  # noqa: BLE001 - errors cross the bridge as data
            return json.dumps(
                {
                    "id": request_id,
                    "error": {"type": type(exc).__name__, "message": str(exc)},
                }
            )
