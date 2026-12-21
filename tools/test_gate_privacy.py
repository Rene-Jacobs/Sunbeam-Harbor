"""Negative controls run against in-memory substitutions only."""
from pathlib import Path
from unittest.mock import patch
import sys
import verify


def rejected(label, check, *args):
    try:
        check(*args)
    except SystemExit:
        print("PASS rejected", label)
        return
    raise RuntimeError("Gate accepted " + label)


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    verify.check_play(folder)
    rejected("unreviewed binary input", verify.scan, b"example.verifier")
    rejected("machine path", verify.scan, b"D:" + b"/Users/example/debug")
    rejected("private marker", verify.scan, "sample.verifier".encode("utf-16le"))
    rejected("key body", verify.scan, b"-----BEGIN " + b"PRIVATE KEY-----\n" + b"x" * 32)
    rejected("foreign asset folder", verify.check_source, folder)
    exe = (folder / "SunbeamHarbor.exe").read_bytes()
    rejected("wrong package content", verify.check_exe, exe.replace(b"avatar.gdc", b"absent.gdc"))
    with patch.dict(verify.APPROVED["images"], {"extra": "unapproved"}):
        rejected("unapproved guide", verify.check_play, folder)
