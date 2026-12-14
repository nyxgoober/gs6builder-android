# hyoshi-core

The platform-independent core of Hyoshi. UIs never import upstream modules or
invoke FFmpeg directly; they call `hyoshi.service.Service` through `hyoshi.bridge.Bridge`.

| Module | Role |
|---|---|
| `hyoshi/service.py` | The methods a UI can call (`init`, `new_project`, `check_chart`, `convert_chart`, `build_zip`, `compile_chart`, `import_zip`, `import_level`, ...) and the scratch directories |
| `hyoshi/bridge.py` | JSON-lines RPC dispatcher with progress events; transport-agnostic, public methods only |
| `hyoshi/server.py` | Desktop transport: the protocol over stdin/stdout (`python -m hyoshi`) |
| `hyoshi/android.py` | Android transport: called from Kotlin through Chaquopy |
| `hyoshi/ffmpeg.py` | ffmpeg discovery and the `FfmpegRunner` seam |
| `hyoshi/upstream_fixes.py` | Extra chart formats layered over upstream (adapted from SekaiPy) |
| `gs6_api.py` | Headless port of upstream `main.py` |
| `shims/fmod_toolkit.py` | Stand-in for UnityPy's unneeded `fmod_toolkit` |
| `upstream/` | Synced, git-ignored: upstream modules and the base bundles |

## Run it from source

```sh
./sync.sh                                   # once: fills core/upstream/
python -m pip install --only-binary=:all: --no-deps -r core/requirements/desktop.txt
cd core && python -m pytest                 # includes a real chart compile
```

Talk to it by hand:

```sh
cd core && printf '%s\n' '{"id":1,"method":"init"}' '{"id":2,"method":"new_project"}' | python -m hyoshi
```

`init` needs no arguments on desktop: ffmpeg comes from `HYOSHI_FFMPEG`, the `imageio-ffmpeg`
wheel or `PATH`; the bases from `HYOSHI_BASES` or `upstream/bases`; scratch files go to
`HYOSHI_DATA_DIR` or the per-user data folder.

Methods with a `log` parameter (`compile_chart`, `import_level`) stream progress events
(`{"id": n, "progress": "..."}`) before their result. Output files are written to the scratch
folder returned by the `build_zip` / `compile_chart` results; moving them is the host's job.

See `docs/ARCHITECTURE.md` for how the hosts use it.
