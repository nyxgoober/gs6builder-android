"""The desktop transport, end to end: a real ``python -m hyoshi`` child process."""

import json
import os
import subprocess
import sys

import pytest

CORE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def start(tmp_path):
    env = dict(os.environ, PYTHONPATH=CORE, HYOSHI_DATA_DIR=str(tmp_path))
    return subprocess.Popen(
        [sys.executable, "-X", "utf8", "-u", "-m", "hyoshi"],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        text=True, encoding="utf-8", env=env, cwd=str(tmp_path),
    )


def ask(proc, request):
    proc.stdin.write(json.dumps(request, ensure_ascii=False) + "\n")
    proc.stdin.flush()
    return json.loads(proc.stdout.readline())


@pytest.fixture
def proc(tmp_path):
    if not os.path.isfile(os.path.join(CORE, "upstream", "encode.py")):
        pytest.skip("run ./sync.sh first")
    p = start(tmp_path)
    yield p
    p.stdin.close()
    p.wait(timeout=10)


def test_requests_are_answered_in_order(proc):
    a = ask(proc, {"id": 1, "method": "new_uuid"})
    b = ask(proc, {"id": 2, "method": "new_project"})
    assert a["id"] == 1 and len(a["result"]["id"]) == 73
    assert b["id"] == 2 and b["result"]["charts"][0]["difficulty"] == "master"


def test_unknown_methods_and_garbage_are_answered_not_fatal(proc):
    assert ask(proc, {"id": 1, "method": "_exit"})["error"]["type"] == "AttributeError"
    proc.stdin.write("this is not json\n")
    proc.stdin.flush()
    assert json.loads(proc.stdout.readline())["error"]["type"] == "JSONDecodeError"
    assert ask(proc, {"id": 2, "method": "new_uuid"})["id"] == 2


def test_stray_prints_never_reach_the_protocol_stream(proc):
    # init prints nothing, but anything a library prints must land on stderr, not stdout.
    r = ask(proc, {"id": 1, "method": "versions"})
    assert r["result"]["python"] and r["id"] == 1


def test_non_ascii_survives_the_pipe(proc, tmp_path):
    from hyoshi.ffmpeg import find_ffmpeg

    ffmpeg = find_ffmpeg()
    if not ffmpeg:
        pytest.skip("no ffmpeg available")
    chart = tmp_path / "テスト譜面.sus"
    chart.write_text(open(os.path.join(os.path.dirname(__file__), "fixture.sus"), encoding="utf-8").read(),
                     encoding="utf-8")
    assert "error" not in ask(proc, {"id": 1, "method": "init", "params": [ffmpeg, "", str(tmp_path)]})
    r = ask(proc, {"id": 2, "method": "check_chart", "params": [str(chart)]})
    assert r["result"] == {"status": "ok", "combo": 4, "offset_ms": 0}
