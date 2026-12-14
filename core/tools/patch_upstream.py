"""Patches the synced upstream ``encode.py`` for UnityPy 1.25. Run it after ``sync.sh``.

Upstream copies ``ObjectReader`` attributes by name. UnityPy 1.25 renamed ``stripped`` and made
``version`` and ``version2`` read-only, so copy the whole object instead. The build fails here
if upstream has changed the function, rather than overwriting their edit.
"""

import pathlib
import sys

ENCODE = pathlib.Path(__file__).resolve().parents[1] / "upstream" / "encode.py"

OLD = '''def _copy_object_reader(src, new_pathid: int):
    from UnityPy.files import ObjectReader

    obj = ObjectReader.__new__(ObjectReader)
    for a in (
        "type_id",
        "class_id",
        "serialized_type",
        "stripped",
        "is_destroyed",
        "assets_file",
        "reader",
        "byte_start",
        "byte_size",
        "version",
        "version2",
    ):
        setattr(obj, a, getattr(src, a))
    obj.path_id = new_pathid
    obj.data = b""
    return obj
'''

NEW = '''def _copy_object_reader(src, new_pathid: int):
    import copy

    obj = copy.copy(src)
    obj.path_id = new_pathid
    obj.data = None  # read the original bytes
    return obj
'''


def main() -> None:
    text = ENCODE.read_text(encoding="utf-8")
    if NEW in text:
        print("encode.py is already patched")
        return
    if text.count(OLD) != 1:
        sys.exit("patch_upstream: _copy_object_reader in encode.py has changed; update this patch")
    ENCODE.write_text(text.replace(OLD, NEW), encoding="utf-8")
    print("patched encode.py")


if __name__ == "__main__":
    main()
