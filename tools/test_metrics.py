import runpy
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

metrics = runpy.run_path(str(Path(__file__).resolve().parents[1] / "bin/flamenco-greeter"))["widget_metrics"]


class MetricsTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.base = Path(folder.name)
        self.previous = {}

    def write(self, name, value):
        path = self.base / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(value)

    def sample(self, *kinds):
        return metrics(kinds, self.previous, self.base, self.base)

    @patch("shutil.which", return_value=None)
    def test_resources(self, _):
        self.write("stat", "cpu 10 0 0 90 0 0 0 0 3 0\n")
        self.write("meminfo", "MemTotal: 100 kB\nMemAvailable: 40 kB\n")
        self.write("hwmon/hwmon0/name", "k10temp")
        self.write("hwmon/hwmon0/temp1_input", "52000")
        self.write("drm/card0/device/gpu_busy_percent", "0")
        self.write("drm/card1/device/gpu_busy_percent", "72")
        self.write("drm/card1/device/hwmon/hwmon1/temp1_input", "63500")
        self.assertNotIn("cpu", self.sample("resources"))
        self.write("stat", "cpu 35 0 0 160 5 0 0 0 10 0\n")
        data = self.sample("resources")
        self.assertEqual(data["cpu"], 25)
        self.assertEqual(data["cpuTemp"], 52)
        self.assertEqual(data["ramUsed"], 60 * 1024)
        self.assertEqual(data["gpus"], [{"usage": 0, "temp": None}, {"usage": 72, "temp": 63.5}])

    @patch("shutil.which", return_value=None)
    def test_missing_sensors(self, _):
        self.assertEqual(self.sample("resources"), {"cpuTemp": None, "gpus": []})

    @patch("shutil.which", return_value="nvidia-smi")
    def test_nvidia(self, _):
        with patch.dict(metrics.__globals__, run_out=lambda *a, **kw: (0, "30, 55\nN/A, 48", "")):
            self.assertEqual(self.sample("resources")["gpus"],
                             [{"usage": 30, "temp": 55}, {"usage": None, "temp": 48}])

    @patch("time.monotonic", side_effect=[1, 3, 5])
    def test_network(self, _):
        for rx, tx in [(10, 10), (110, 70), (0, 0)]:
            self.write("net/dev", f"eth0: {rx} 0 0 0 0 0 0 0 {tx}\nlo: 999 0 0 0 0 0 0 0 999")
            data = self.sample("network")
            self.assertEqual(data, {"download": 50, "upload": 30} if rx == 110 else {})


if __name__ == "__main__":
    unittest.main()
