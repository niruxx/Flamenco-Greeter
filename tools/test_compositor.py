import os
import runpy
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

launcher = runpy.run_path(str(Path(__file__).resolve().parents[1] / "bin/flamenco-greeter"))
launch = launcher["cmd_launch"]


class CompositorTests(unittest.TestCase):
    def test_selection(self):
        for available, preferred, expected in [
            ({"niri", "Hyprland"}, "", "niri"),
            ({"niri", "Hyprland"}, "hyprland", "hyprland"),
            ({"Hyprland", "sway"}, "", "hyprland"),
            ({"start-hyprland"}, "niri", "hyprland"),
            ({"sway"}, "hyprland", "sway"),
            (set(), "niri", None),
        ]:
            with self.subTest(available=available, preferred=preferred), patch(
                "shutil.which", side_effect=available.__contains__
            ):
                self.assertEqual(launcher["installed_compositor"](preferred), expected)

    @patch("builtins.input", return_value="no")
    @patch("builtins.print")
    def test_enable(self, output, confirm):
        with patch("shutil.which", side_effect={"Hyprland"}.__contains__):
            launcher["cmd_enable"]([])
            self.assertIn("--command hyprland", str(output.call_args_list))
        confirm.reset_mock()
        with patch("shutil.which", return_value=None):
            self.assertNotEqual(launcher["cmd_enable"]([]), 0)
            confirm.assert_not_called()

    @patch.dict(os.environ)
    @patch("os.execvpe")
    @patch("shutil.which", side_effect={"Hyprland"}.__contains__)
    def test_removed_niri(self, which, execute):
        with tempfile.TemporaryDirectory() as tmp, patch.dict(
            launch.__globals__, qs_bin=lambda: "qs", ui_loads=lambda *_: (True, ""),
            pick_active_theme=lambda *_: None, text_login=self.fail
        ):
            (Path(tmp) / "shell.qml").touch()
            config = Path(tmp) / "custom.kdl"
            config.write_text("niri-only")
            launch(["--command", "niri", "--cache-dir", tmp, "-p", tmp, "-C", str(config), "--debug"])
            binary, argv, _ = execute.call_args.args
            self.assertEqual(binary, "Hyprland")
            self.assertNotIn("niri-only", Path(argv[-1]).read_text())


class BiriTests(unittest.TestCase):
    def test_biri_override_and_fallback(self):
        render = launcher["niri_config"]
        with tempfile.TemporaryDirectory() as tmp:
            override = Path(tmp) / "flamenco-biri.kdl"
            override.touch()
            for supported in (False, True):
                with patch.dict(render.__globals__, BIRI_OVERRIDE=override, has_biri=lambda: supported):
                    self.assertEqual(str(override) in render("", "true", {}, None), supported)
                    self.assertNotIn(str(override), render("", "true", {}, None, overrides=False))

    def test_only_installed_desktop_sessions(self):
        sessions = launcher["list_sessions"]
        with tempfile.TemporaryDirectory() as tmp, patch.dict(
            sessions.__globals__, session_dirs=lambda: [(Path(tmp), "wayland")],
            has_biri=lambda: True, run_out=lambda *a, **kw: (0, "flamenco biri init", "")
        ), patch("shutil.which", return_value="flamenco"):
            self.assertEqual(sessions(), [])
            for sid, name in [("gnome", "GNOME"), ("niri", "Biri"), ("flamenco", "Flamenco Shell")]:
                (Path(tmp) / f"{sid}.desktop").write_text(
                    f"[Desktop Entry]\nName={name}\nExec={sid}\n")
            self.assertEqual([s["name"] for s in sessions()], ["GNOME", "Biri"])


if __name__ == "__main__":
    unittest.main()
