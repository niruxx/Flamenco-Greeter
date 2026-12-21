"""One local widget request per systemd socket connection. No user-supplied paths."""
import json
import os
from pathlib import Path
import socket
import struct
import subprocess
import sys
import tempfile

LAYOUT = Path("/var/cache/flamenco-greeter/state/widgets.json")
SOCKET = "/run/flamenco-widgets.sock"
LIMIT = 256 * 1024
TYPES = {"clock", "calendar", "weather", "battery", "system", "resources", "network", "storage", "note"}


def require(condition):
    if not condition:
        raise ValueError("Invalid widget layout")


def fraction(value):
    require(type(value) in (int, float) and 0 <= value <= 1)
    return value


def validate(data):
    widgets = data.get("widgets", [])
    require(isinstance(widgets, list) and len(widgets) <= 64)
    ids = set()
    for w in widgets:
        require(w["type"] in TYPES and isinstance(w["id"], str) and 0 < len(w["id"]) <= 128)
        require(w["id"] not in ids)
        ids.add(w["id"])
        fraction(w["x"])
        fraction(w["y"])
        cfg = w.setdefault("config", {})
        require(isinstance(cfg, dict) and cfg.keys() <= {"text", "size", "city", "fahrenheit"})
        require(w.keys() <= {"id", "type", "x", "y", "config"})
        require(type(cfg.get("size", 0)) is int and cfg.get("size", 0) in range(3))
        require(type(cfg.get("fahrenheit", False)) is bool)
        for key in ("text", "city"):
            require(isinstance(cfg.get(key, ""), str) and len(cfg.get(key, "")) <= 8192)
    style = data.get("clockStyle", "Google Sans")
    require(style in ("Google Sans", "Rounded", "Bold", "Thin"))
    y = data.get("clockY", -1)
    positions = data.get("positions", {})
    require(isinstance(positions, dict) and positions.keys() <= {"auth", "status", "media", "actions"})
    for pos in positions.values():
        require(pos.keys() == {"x", "y"})
        fraction(pos["x"])
        fraction(pos["y"])
    flags = {key: data.get(key, True) for key in ("showClock", "showStatus", "showMedia", "showActions")}
    require(all(type(v) is bool for v in flags.values()))
    return dict(positions=positions, **flags, widgets=widgets, clockStyle=style, clockX=fraction(data.get("clockX", 0.5)),
                clockY=-1 if y == -1 else fraction(y))


def transact(path, request):
    current = json.loads(path.read_text()) if path.exists() else {}
    if request is None:
        return dict(validate(current), locked=bool(current.get("locked")))
    # The admin's lock flag is never writable by the session.
    if current.get("locked"):
        raise PermissionError("Widget editing locked")
    layout = validate(request)
    path.parent.mkdir(exist_ok=True)
    with tempfile.NamedTemporaryFile("w", dir=path.parent, delete=False) as tmp:
        json.dump(dict(layout, locked=False), tmp, ensure_ascii=False)
    os.replace(tmp.name, path)
    return True


def serve():
    with socket.socket(fileno=0) as conn:
        conn.settimeout(4)
        _, uid, _ = struct.unpack("3i", conn.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
        with conn.makefile("rb") as stream:
            raw = stream.readline(LIMIT + 1)
        require(len(raw) <= LIMIT and raw.endswith(b"\n"))
        state = subprocess.check_output(["/usr/bin/loginctl", "show-user", str(uid), "-p", "State", "--value"],
                                        timeout=3, text=True).strip()
        if state != "active":
            raise PermissionError("Only active sessions can access the login layout")
        reply = json.dumps(transact(LAYOUT, json.loads(raw)), ensure_ascii=False)
        conn.sendall(reply.encode() + b"\n")


def client():
    with socket.socket(socket.AF_UNIX) as conn:
        conn.settimeout(8)
        conn.connect(SOCKET)
        conn.sendall(sys.stdin.buffer.readline(LIMIT + 1))
        reply = conn.makefile("rb").readline()
        if not reply:
            raise RuntimeError("Widget layout request refused")
        sys.stdout.buffer.write(reply)


if __name__ == "__main__":
    if sys.argv[1:] == ["serve"]:
        serve()
    else:
        client()
