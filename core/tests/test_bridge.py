import json

from hyoshi.bridge import Bridge


class FakeApi:
    def add(self, a, b):
        return a + b

    def boom(self):
        raise ValueError("nope")

    def slow(self, steps, log=print):
        for i in range(steps):
            log(f"step {i}")
        return "done"

    def opaque(self):
        return object()

    def _private(self):
        return "secret"


def call(bridge, **request):
    return json.loads(bridge.handle(json.dumps(request)))


def test_result():
    assert call(Bridge(FakeApi()), id=1, method="add", params=[2, 3]) == {"id": 1, "result": 5}


def test_kwargs():
    assert call(Bridge(FakeApi()), id=1, method="add", params=[2], kwargs={"b": 4})["result"] == 6


def test_error_crosses_as_data():
    r = call(Bridge(FakeApi()), id=2, method="boom")
    assert r == {"id": 2, "error": {"type": "ValueError", "message": "nope"}}


def test_progress_events_carry_the_request_id():
    events = []
    bridge = Bridge(FakeApi(), on_event=events.append)
    r = call(bridge, id=9, method="slow", params=[2])
    assert r["result"] == "done"
    assert events == [{"id": 9, "progress": "step 0"}, {"id": 9, "progress": "step 1"}]


def test_private_and_unknown_methods_are_refused():
    bridge = Bridge(FakeApi())
    assert call(bridge, id=1, method="_private")["error"]["type"] == "AttributeError"
    assert call(bridge, id=1, method="__class__")["error"]["type"] == "AttributeError"
    assert call(bridge, id=1, method="missing")["error"]["type"] == "AttributeError"


def test_malformed_request_does_not_raise():
    r = json.loads(Bridge(FakeApi()).handle("{not json"))
    assert r["id"] is None and r["error"]["type"] == "JSONDecodeError"


def test_unserialisable_result_is_an_error_not_a_crash():
    r = call(Bridge(FakeApi()), id=3, method="opaque")
    assert r["id"] == 3 and r["error"]["type"] == "TypeError"
