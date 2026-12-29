"""Test the shared layout without touching the live greeter or locking the session."""
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "data"))
from widgets import transact


class LayoutTest(unittest.TestCase):
    def test_lock_and_validation(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "widgets.json"
            data = json.loads((ROOT / "tools/demo-widgets.json").read_text())
            transact(path, data)
            self.assertEqual(transact(path, None)["widgets"], data["widgets"])
            data["widgets"][0]["x"] = 2
            with self.assertRaises(ValueError):
                transact(path, data)
            data["locked"] = True
            path.write_text(json.dumps(data))
            with self.assertRaises(PermissionError):
                transact(path, {"locked": False, "widgets": []})

    @unittest.skipUnless(shutil.which("qs") and os.getenv("WAYLAND_DISPLAY"), "needs a Quickshell session")
    def test_round_trip(self):
        with tempfile.TemporaryDirectory() as tmp, socket.socket(socket.AF_UNIX) as server:
            base = Path(tmp)
            shell = base / "shell"
            shutil.copytree(ROOT.parent / "Flamenco/shell", shell)
            path = base / "state/widgets.json"
            path.parent.mkdir()
            helper = base / "widgets.py"
            sock = str(base / "layout.sock")
            helper.write_text((ROOT / "data/widgets.py").read_text()
                              .replace("/run/flamenco-widgets.sock", sock)
                              .replace("/var/cache/flamenco-greeter/state/widgets.json", str(path)))
            lock = shell / "Modules/Lock/Lock.qml"
            lock.write_text(lock.read_text().split("    DisplayPower {")[0].replace("locked: root.locked", "locked: false") + "}\n")
            layout = shell / "Services/LoginLayout.qml"
            layout.write_text(layout.read_text().replace("/usr/lib/flamenco-greeter/widgets.py", str(helper)))
            server.bind(sock)
            server.listen()
            server.settimeout(0.2)
            stop = threading.Event()

            def handle():
                while not stop.is_set():
                    try:
                        conn, _ = server.accept()
                    except TimeoutError:
                        continue
                    with conn:
                        subprocess.run([sys.executable, "-I", str(helper), "serve"], stdin=conn, stdout=conn)

            worker = threading.Thread(target=handle, daemon=True)
            worker.start()
            env = dict(os.environ, XDG_CONFIG_HOME=tmp, XDG_CACHE_HOME=tmp, XDG_STATE_HOME=tmp,
                       FLAMENCO_BIN="/usr/bin/false")
            env.pop("FLAMENCO_GREETER_CACHE", None)

            def run(body, **extra):
                (shell / "shell.qml").write_text("""
import QtQuick
import Quickshell
import qs.Services
import qs.Modules.Lock
ShellRoot {
    Timer { running: true; interval: 4000; onTriggered: Qt.quit() }
""" + body + "\n}\n")
                result = subprocess.run(["qs", "-p", str(shell)], env={**env, **extra}, timeout=8,
                                        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
                self.assertIn("LAYOUT_OK", result.stdout)
                for error in ("TypeError", "ReferenceError", "Unable to assign", "Could not sync"):
                    self.assertNotIn(error, result.stdout)

            try:
                run("""
    Timer {
        running: true; interval: 200
        onTriggered: {
            LoginLayout.add("note", {text: "Hello", size: 1});
            LoginLayout.styleClock("Rounded");
            console.log("LAYOUT_OK");
        }
    }
    Timer { running: true; interval: 500; onTriggered: Qt.quit() }
""", FLAMENCO_GREETER_CACHE=tmp)
                run("""
    Lock { id: state }
    LockSurface { id: view; width: 1440; height: 960; ctx: state; output: Quickshell.screens[0] }
    Component.onCompleted: LoginLayout.refresh()
    Timer {
        running: true; interval: 400; repeat: true
        onTriggered: {
            if (!view.sharing || LoginLayout.clockStyle !== "Rounded") return;
            const note = LoginLayout.widgets[0];
            if (note.config.text !== "Hello") return;
            stop();
            state.editingWidgets = true;
            LoginLayout.move(note.id, 0.23, 0.61);
            LoginLayout.configure(note.id, "size", 2);
            LoginLayout.showStatus = false;
            LoginLayout.moveBlock("auth", 0.41, 0.72);
            LoginLayout.moveClock(0.3, 0.4);
            LoginLayout.add("calendar");
            LoginLayout.add("weather");
            console.log("LAYOUT_OK");
            finish.start();
        }
    }
    Timer { id: finish; interval: 1200; onTriggered: Qt.quit() }
""")
                run("""
    Timer {
        running: true; interval: 200
        onTriggered: {
            const w = LoginLayout.widgets[0];
            if (!w) { restart(); return; }
            if (w.x === 0.23 && w.y === 0.61 && w.config.size === 2 &&
                LoginLayout.clockX === 0.3 && LoginLayout.clockY === 0.4 &&
                !LoginLayout.showStatus && LoginLayout.positions.auth.y === 0.72 &&
                LoginLayout.has("calendar") && LoginLayout.has("weather"))
                console.log("LAYOUT_OK");
            Qt.quit();
        }
    }
""", FLAMENCO_GREETER_CACHE=tmp)
            finally:
                stop.set()
                worker.join(2)


if __name__ == "__main__":
    unittest.main()
