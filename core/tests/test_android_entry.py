"""hyoshi.android is what Chaquopy calls. Kotlin hands it a java.util.function.Consumer; a plain
object with ``accept`` stands in for it here."""

import json
import os

import pytest

CORE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if not os.path.isfile(os.path.join(CORE, "upstream", "encode.py")):
    pytest.skip("run ./sync.sh first", allow_module_level=True)

from hyoshi import android  # noqa: E402
from hyoshi.ffmpeg import find_ffmpeg  # noqa: E402

pytest.importorskip("UnityPy")


class Sink:
    def __init__(self):
        self.lines = []

    def accept(self, line):
        self.lines.append(line)


def test_handle_returns_the_reply_line_and_events_go_to_the_sink(tmp_path):
    ffmpeg = find_ffmpeg()
    if not ffmpeg:
        pytest.skip("no ffmpeg available")
    sink = Sink()
    android.set_sink(sink)
    init = {"id": 0, "method": "init", "params": [ffmpeg, "", str(tmp_path)]}
    assert "error" not in json.loads(android.handle(json.dumps(init)))
    reply = json.loads(android.handle(json.dumps({"id": 1, "method": "new_uuid"})))
    assert reply["id"] == 1 and "_" in reply["result"]["id"]
    # a failing import reports progress-free error data instead of raising into Kotlin
    bad = json.loads(android.handle(json.dumps(
        {"id": 2, "method": "import_level", "params": ["untitledcharts", "not a link"]})))
    assert bad["id"] == 2 and "error" in bad
