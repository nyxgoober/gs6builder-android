"""A stand-in for `python -m hyoshi` that speaks the same JSON-lines protocol."""
import json
import sys

sys.stdin.reconfigure(encoding="utf-8")
sys.stdout.reconfigure(encoding="utf-8", newline="\n")


def send(obj):
    sys.stdout.write(json.dumps(obj) + "\n")
    sys.stdout.flush()


print("stray output that is not protocol", flush=True)
for line in sys.stdin:
    req = json.loads(line)
    rid, method, params = req["id"], req["method"], req.get("params", [])
    if method == "init":
        send({"id": rid, "result": {}})
    elif method == "echo":
        send({"id": rid, "result": params})
    elif method == "work":
        send({"id": rid, "progress": "step 1"})
        send({"id": rid, "progress": "step 2"})
        send({"id": rid, "result": "done"})
    elif method == "fail":
        send({"id": rid, "error": {"type": "ValueError", "message": "bad input"}})
    elif method == "die":
        sys.stderr.write("fatal: something broke\n")
        sys.stderr.flush()
        sys.exit(3)
