import json
import os
import runpy
import shutil
import tempfile
import tomllib
import unittest
import xml.etree.ElementTree as ET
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
            ({"sway", "umbriel"}, "", "sway"),
            ({"umbriel", "labwc"}, "", "umbriel"),
            ({"mango"}, "niri", "mango"),
            ({"niri", "labwc"}, "labwc", "labwc"),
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


KB = {"layout": "us,de", "options": "caps:escape", "repeatDelay": 300, "repeatRate": 40, "numlock": False}


class LaunchTests(unittest.TestCase):
    """What each of the newer compositors is started with."""

    def launch(self, name, base=None, invalid=lambda cfg: "", settings=None):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)
        (self.tmp / "shell.qml").touch()
        path = self.tmp / "config/flamenco/settings.json"
        path.parent.mkdir(parents=True)
        path.write_text(json.dumps({"keyboard": KB if settings is None else settings}))
        args = ["--command", name, "--cache-dir", tmp.name, "-p", tmp.name, "--debug"]
        if base is not None:
            (self.tmp / "base").write_text(base)
            args += ["-C", str(self.tmp / "base")]
        self.fallback = []
        with patch.dict(os.environ), patch("os.execvpe") as execute, patch("builtins.print"), \
                patch("shutil.which", side_effect={name}.__contains__), patch.dict(
                    launch.__globals__, qs_bin=lambda: "qs", ui_loads=lambda *_: (True, ""),
                    pick_active_theme=lambda *_: None, umbriel_invalid=invalid, mango_invalid=invalid,
                    text_login=lambda why, cache: self.fallback.append(why) or 1):
            launch(args)
            return (execute.call_args.args[1], dict(os.environ)) if execute.called else (None, None)

    def test_umbriel(self):
        argv, _ = self.launch("umbriel", base="[general]")
        self.assertEqual(argv[:2], ["umbriel", "-c"])
        d = tomllib.loads(Path(argv[2]).read_text())
        self.assertEqual(d["include"]["files"], [str((self.tmp / "base").resolve())])
        self.assertIn("run-greeter.sh; umbriel msg session-quit skip-confirmation", d["general"]["autostart"][0])
        self.assertEqual(d["input"]["keyboard"], {"layout": "us,de", "options": "caps:escape", "repeat_delay": 300,
                                                  "repeat_rate": 40, "numlock_toggle": False})
        self.assertNotIn("keybinds", d)

    @unittest.skipUnless(shutil.which("umbriel"), "needs Umbriel")
    def test_umbriel_accepts_config(self):
        with tempfile.TemporaryDirectory() as tmp:
            base, cfg = Path(tmp) / "base.toml", Path(tmp) / "umbriel.toml"
            base.write_text("[general]\nautostart = [\"true\"]\n")
            for path in ("", str(base)):
                cfg.write_text(launcher["umbriel_config"](path, "true", KB, ("Adwaita", 24), {"eDP-1": 1.75}))
                self.assertEqual(launcher["umbriel_invalid"](cfg), "")

    def test_umbriel_scale_sync(self):
        with tempfile.TemporaryDirectory() as tmp, patch.dict(os.environ, XDG_CONFIG_HOME=tmp):
            root = Path(tmp)
            (root / "flamenco").mkdir()
            (root / "flamenco/settings.json").write_text('{"configVersion":1}')
            config = root / "umbriel/flamenco.toml"
            config.parent.mkdir()
            config.write_text('[output."eDP-1"]\nscale=1.75\nmode="unused"\n[output.DP-2]\nscale=1\n')
            launcher["stage_user"](root / "slot", root, "test")
            scales = json.loads((root / "slot/settings.json").read_text())["umbrielScales"]
            generated = launcher["umbriel_config"]("", "true", {}, None, scales)
            self.assertEqual(tomllib.loads(generated)["output"], {"eDP-1": {"scale": 1.75}, "DP-2": {"scale": 1}})
            config.write_text("[broken")
            self.assertEqual(launcher["umbriel_scales"](), {})

    def test_umbriel_invalid(self):
        argv, _ = self.launch("umbriel", base="x", invalid=lambda c: "bad" if "[include]" in c.read_text() else "")
        self.assertNotIn("include", tomllib.loads(Path(argv[2]).read_text()))
        self.assertEqual(self.launch("umbriel", invalid=lambda c: "bad"), (None, None))
        self.assertIn("bad", self.fallback[0])

    def test_mango(self):
        argv, _ = self.launch("mango", base="gappih=1")
        self.assertEqual([argv[0], argv[1], argv[3]], ["mango", "-c", "-s"])
        self.assertIn("run-greeter.sh; mmsg dispatch quit", argv[4])
        lines = Path(argv[2]).read_text().splitlines()
        self.assertIn(f"source={(self.tmp / 'base').resolve()}", lines)
        for line in ("xkb_rules_layout=us,de", "repeat_rate=40", "numlock_on=0"):
            self.assertIn(line, lines)
        # a config Mango complains about doesn't keep the greeter from starting
        argv, _ = self.launch("mango", base="x", invalid=lambda c: "bad")
        self.assertNotIn("source=", Path(argv[2]).read_text())

    def test_labwc(self):
        argv, env = self.launch("labwc")
        self.assertEqual([argv[0], argv[1], argv[3]], ["labwc", "-C", "-S"])
        self.assertEqual((env["XKB_DEFAULT_LAYOUT"], env["XKB_DEFAULT_OPTIONS"]), ("us,de", "caps:escape"))
        root = ET.parse(Path(argv[2]) / "rc.xml").getroot()
        self.assertEqual(root.findtext("keyboard/repeatDelay"), "300")
        self.assertEqual(root.findtext("keyboard/numlock"), "off")
        # any binding keeps labwc from loading its own, which open a terminal
        self.assertEqual([a.get("name") for a in root.iter("action")], ["None", "None"])

    def test_labwc_base(self):
        base = """<openbox_config xmlns="http://openbox.org/3.4/rc"><core><gap>4</gap></core><keyboard>
            <repeatRate>9</repeatRate><keybind key="A-x"><action name="Close"/></keybind></keyboard></openbox_config>"""
        argv, _ = self.launch("labwc", base=base)
        root = ET.parse(Path(argv[2]) / "rc.xml").getroot()
        self.assertEqual(root.findtext("core/gap"), "4")
        self.assertEqual([e.text for e in root.iter("repeatRate")], ["40"])
        self.assertEqual([k.get("key") for k in root.iter("keybind")], ["A-x"])
        argv, _ = self.launch("labwc", base="<broken")
        self.assertTrue(ET.parse(Path(argv[2]) / "rc.xml"))


class KeyRepeatTests(unittest.TestCase):
    def test_sway_and_hyprland_conf(self):
        sway = launcher["sway_config"]("", "true", KB)
        self.assertIn("input type:keyboard repeat_delay 300\n", sway)
        self.assertIn("input type:keyboard repeat_rate 40\n", sway)
        hyprland = launcher["hypr_conf_config"]("", "true", KB)
        self.assertIn("    repeat_delay = 300\n    repeat_rate = 40\n", hyprland)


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
