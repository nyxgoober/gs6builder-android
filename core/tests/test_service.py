"""Drives the real service against the real upstream modules and packages.

Needs ``sync.sh`` to have run (core/upstream/) and the desktop requirements installed;
skipped otherwise so the bridge tests still run anywhere.
"""

import json
import os
import subprocess
import sys

import pytest

CORE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if not os.path.isfile(os.path.join(CORE, "upstream", "encode.py")):
    pytest.skip("run ./sync.sh first", allow_module_level=True)

from hyoshi.bridge import Bridge  # noqa: E402
from hyoshi.ffmpeg import find_ffmpeg  # noqa: E402
from hyoshi.service import Service  # noqa: E402

pytest.importorskip("UnityPy")
FFMPEG = find_ffmpeg()
needs_ffmpeg = pytest.mark.skipif(FFMPEG is None, reason="no ffmpeg available")

SUS = """#TITLE "fixture"
#BPM01: 120
#00002: 4
#00008: 01
#00011: 11000000
#00112: 00110000
#00213: 11001100
#00314: 00001100
"""


@pytest.fixture
def service(tmp_path):
    s = Service()
    if FFMPEG:
        s.init(ffmpeg=FFMPEG, data_dir=str(tmp_path / "data"))
    return s


@pytest.fixture
def media(tmp_path):
    from PIL import Image

    jacket = tmp_path / "jacket.png"
    Image.new("RGB", (64, 64), (200, 60, 90)).save(jacket)
    track = tmp_path / "track.flac"
    for name, secs in (("track.flac", 3), ("pre.flac", 2)):
        subprocess.run(
            [FFMPEG, "-loglevel", "error", "-y", "-f", "lavfi", "-i",
             f"sine=frequency=440:duration={secs}", str(tmp_path / name)],
            check=True,
        )
    chart = tmp_path / "master.sus"
    chart.write_text(SUS)
    return {"jacket": str(jacket), "track": str(track),
            "track_pre": str(tmp_path / "pre.flac"), "chart": str(chart)}


def filled_project(service, media):
    p = service.new_project()
    p.update(jacket=media["jacket"], track=media["track"], track_pre=media["track_pre"],
             title="テスト Chart", charter="c", lyricist="l", composer="co", arranger="a",
             artist="ar", vocals="v")
    p["charts"] = [{"difficulty": "master", "level": 5, "path": media["chart"], "lenient": False}]
    return p


def test_methods_refuse_to_run_before_init():
    with pytest.raises(RuntimeError, match="init"):
        Service().check_chart("x.sus")


def test_new_project_and_uuid_follow_the_game_format():
    import gs6_api

    s = Service()
    assert gs6_api.validate_double_uuid(s.new_project()["identifier"])
    assert gs6_api.validate_double_uuid(s.new_uuid()["id"])


def test_init_reports_a_missing_ffmpeg(monkeypatch, tmp_path):
    monkeypatch.setenv("HYOSHI_FFMPEG", str(tmp_path / "nope"))
    with pytest.raises(RuntimeError, match="ffmpeg was not found"):
        Service().init(data_dir=str(tmp_path))


@needs_ffmpeg
def test_check_chart(service, media):
    assert service.check_chart(media["chart"]) == {"status": "ok", "combo": 4, "offset_ms": 0}
    assert service.check_chart(media["track"])["status"] == "error"


@needs_ffmpeg
def test_an_empty_project_lists_what_is_missing(service):
    res = service.build_zip(service.new_project())
    assert "Jacket is required." in res["errors"]


@needs_ffmpeg
def test_build_zip_accepts_an_object_or_json_text(service, media):
    p = filled_project(service, media)
    for arg in (p, json.dumps(p)):
        res = service.build_zip(arg)
        assert res["errors"] == [], res
        assert os.path.isfile(res["path"]) and res["path"].startswith(service.out_dir)


@needs_ffmpeg
def test_zip_round_trips_through_import(service, media):
    p = filled_project(service, media)
    path = service.build_zip(p)["path"]
    back = service.import_zip(path)
    assert back["title"] == p["title"] and back["identifier"] == p["identifier"]
    assert os.path.isfile(back["track"]) and back["charts"][0]["difficulty"] == "master"


@needs_ffmpeg
def test_compile_makes_android_and_ios_bundles_with_progress(tmp_path, media):
    s = Service()
    s.init(ffmpeg=FFMPEG, data_dir=str(tmp_path / "data"))
    events = []
    bridge = Bridge(s, on_event=events.append)
    request = {"id": 5, "method": "compile_chart", "params": [filled_project(s, media)]}
    res = json.loads(bridge.handle(json.dumps(request)))["result"]
    assert res["errors"] == [], res
    assert len(res["outputs"]) == 2 and all(os.path.getsize(o) > 0 for o in res["outputs"])
    assert all(o.endswith(".chart.gs6") for o in res["outputs"]), res["outputs"]
    assert events and all(e["id"] == 5 for e in events)
    assert any(e["progress"].startswith("ffmpeg wav:") for e in events)


@needs_ffmpeg
def test_convert_chart_round_trips_the_new_formats(service, media):
    for fmt in ("mmws", "ccmmws", "unchmmws"):
        out = service.convert_chart(media["chart"], fmt)
        assert out["status"] == "ok" and out["path"].endswith("master." + fmt), out
        assert service.check_chart(out["path"])["combo"] == 4


@needs_ffmpeg
def test_convert_chart_writes_every_output_format(service, media):
    from hyoshi.upstream_fixes import EXPORT_FORMATS

    for fmt, ext in EXPORT_FORMATS.items():
        out = service.convert_chart(media["chart"], fmt)
        assert out["path"].endswith(ext) and os.path.getsize(out["path"]) > 0


@needs_ffmpeg
def test_an_mmws_chart_compiles_with_an_alt_vocal_jacket(service, media):
    p = filled_project(service, media)
    p["charts"][0]["path"] = service.convert_chart(media["chart"], "mmws")["path"]
    p["default_vocal_name"] = "d"
    p["alt_vocals"] = [{"name": "n", "vocals": "v", "vocal_type": "sekai",
                        "audio": media["track"], "preview": media["track_pre"],
                        "jacket": media["jacket"]}]
    res = service.compile_chart(p, log=lambda _m: None)
    assert res["errors"] == [], res


def test_compile_jacket_with_an_extra_image(tmp_path, monkeypatch):
    """Takes upstream's object-copy path, which depends on UnityPy internals."""
    import encode
    import UnityPy
    from PIL import Image

    monkeypatch.setattr(UnityPy.config, "FALLBACK_UNITY_VERSION", "2022.3.62f2")
    monkeypatch.setattr(encode, "_encrypt_ab", lambda data: data)  # so it can be read back
    image = str(tmp_path / "jacket.png")
    Image.new("RGB", (64, 64), "red").save(image)
    out = str(tmp_path / "jacket_bundle")
    template = os.path.join(CORE, "upstream", "bases", "jacket_android")
    encode._compile_jacket(out, image, "jacket_s_999", template, {"jacket_s_999_an": image})

    names = [o.read().m_Name for o in UnityPy.load(out).objects if o.type.name == "Texture2D"]
    assert sorted(names) == ["jacket_s_999", "jacket_s_999_an"]
