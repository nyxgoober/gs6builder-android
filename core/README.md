# hyoshi-core

The platform-independent core of Hyoshi. UIs never import upstream modules or
invoke FFmpeg directly — they go through this package.

## What is here

| Module | Role |
|---|---|
| `hyoshi/bridge.py` | JSON-lines RPC dispatcher with progress events; transport-agnostic |
| `hyoshi/ffmpeg.py` | `FfmpegRunner` seam — `SubprocessRunner` now, PyAV later (iOS) |

## What is not here yet

`gs6_api.py` and the upstream modules (`charts.py`, `encode.py`,
`untitledcharts.py`, `ccarchive.py`, `deps.py`) still live in
`app/src/main/python/`, and `sync.sh` still copies them there for the Android
build. Moving them into this package is the next step; until then, a UI can
construct a `Bridge` with the existing `gs6_api` module:

```python
import gs6_api
from hyoshi.bridge import Bridge

bridge = Bridge(gs6_api, on_event=lambda event: print(json.dumps(event)))
response = bridge.handle(
    json.dumps({"id": 1, "method": "new_project", "params": []})
)
```

Methods with a `log` parameter (`compile_chart`, `import_level`) automatically
receive a progress callback, so callers no longer need Chaquopy's
`Consumer<String>` shim.

## Runner setup

```python
from hyoshi.ffmpeg import SubprocessRunner, set_runner

set_runner(SubprocessRunner(ffmpeg="/path/to/ffmpeg"))
```

See `docs/ARCHITECTURE.md` for the full fork plan.
