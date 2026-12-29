"""Every file `make install` ships has to be in the Fedora spec, or rpmbuild refuses to package it."""
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MACROS = {"%{name}": "flamenco-greeter", "%{_bindir}": "/usr/bin", "%{_datadir}": "/usr/share", "%{_prefix}": "/usr"}


class PackagingTests(unittest.TestCase):
    def test_fedora_file_list(self):
        listed = (ROOT / "packaging/fedora/flamenco-greeter.spec").read_text().split("%files\n", 1)[1]
        for macro, value in MACROS.items():
            listed = listed.replace(macro, value)
        listed = listed.split()
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(["make", "-C", str(ROOT), "install", f"DESTDIR={tmp}", "PREFIX=/usr"],
                           check=True, capture_output=True)
            installed = ["/" + str(p.relative_to(tmp)) for p in Path(tmp).rglob("*") if p.is_symlink() or p.is_file()]
        self.assertEqual([f for f in installed if not any(
            f == entry or entry.endswith("/") and f.startswith(entry) for entry in listed)], [])
        self.assertEqual([e for e in listed if not any(f == e or f.startswith(e) for f in installed)], [])


if __name__ == "__main__":
    unittest.main()
