#!/usr/bin/env python3
"""Draw the README artwork from Flamenco Shell's own palettes.

    tools/readme-assets.py                    banners + diagram into docs/assets
    tools/readme-assets.py wallpapers DIR     one abstract wallpaper per palette (SVG), for screenshots

Plain SVG, so GitHub renders it inline. Colors come from the shell's
Commons/Palettes.qml (linked into greeter/ by `make dev`), the same source the
shell's README art uses, so both READMEs stay in step. Re-run after palette changes.
"""
import re
import sys
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
PALETTES = ROOT / "greeter/Commons/Palettes.qml"
FONT = "Inter, 'Google Sans', Roboto, 'Segoe UI', 'Helvetica Neue', Arial, sans-serif"


def load_palettes():
    if not PALETTES.exists():
        sys.exit(f"readme-assets: {PALETTES} not found; run `make dev` first")
    src = PALETTES.read_text()
    names = re.findall(r'"([a-z0-9]+)"', re.search(r"(?:builtin|names):\s*\[(.*?)\]", src).group(1))
    labels = dict(re.findall(r'(\w+):\s*"([^"]+)"', re.search(r"(?:builtinLabels|labels):\s*\(\{(.*?)\}\)", src, re.S).group(1)))
    schemes = {}
    for name in names:
        block = src[src.index(f"{name}: {{", src.index("schemes:")):]
        schemes[name] = {mode: dict(re.findall(r'(\w+):\s*"(#[0-9a-fA-F]{6})"',
                                                re.search(mode + r":\s*\{(.*?)\}", block, re.S).group(1)))
                         for mode in ("dark", "light")}
    return names, labels, schemes


def svg(w, h, body, title):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" '
            f'role="img" aria-label="{escape(title)}">\n<title>{escape(title)}</title>\n{body}\n</svg>\n')


def flame(x, y, s, fg, glow):
    """The Flamenco badge (same as the shell's): gradient squircle + flame, top-left at (x, y), size s."""
    k = s / 128
    return f'''<g transform="translate({x} {y}) scale({k})">
  <rect x="8" y="8" width="112" height="112" rx="30" fill="url(#badge)"/>
  <path fill="{fg}" d="M64 20c6 18 26 30 26 56 0 19-12 32-26 32S38 95 38 77c0-13 7-22 13-28 0 11 4 18 11 20-5-15-3-33 2-49z"/>
  <path fill="{glow}" opacity=".85" d="M64 66c3 9 12 13 12 24 0 8-5 13-12 13s-12-5-12-12c0-6 3-10 6-13 0 5 2 8 5 9-2-7-1-14 1-21z"/>
</g>'''


def defs(p, mode, extra=""):
    return f'''<defs>
  <linearGradient id="badge" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="{p["accent"]}"/><stop offset="1" stop-color="{p["accent2"]}"/>
  </linearGradient>
  <radialGradient id="blobA" cx="0.5" cy="0.5" r="0.5">
    <stop offset="0" stop-color="{p["accent"]}" stop-opacity="{.38 if mode == "dark" else .22}"/>
    <stop offset="1" stop-color="{p["accent"]}" stop-opacity="0"/>
  </radialGradient>
  <radialGradient id="blobB" cx="0.5" cy="0.5" r="0.5">
    <stop offset="0" stop-color="{p["accent2"]}" stop-opacity="{.30 if mode == "dark" else .22}"/>
    <stop offset="1" stop-color="{p["accent2"]}" stop-opacity="0"/>
  </radialGradient>
  <radialGradient id="blobC" cx="0.5" cy="0.5" r="0.5">
    <stop offset="0" stop-color="{p["accent3"]}" stop-opacity="{.28 if mode == "dark" else .18}"/>
    <stop offset="1" stop-color="{p["accent3"]}" stop-opacity="0"/>
  </radialGradient>
  <filter id="soft" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="10" stdDeviation="14" flood-color="#000" flood-opacity="{.35 if mode == "dark" else .12}"/></filter>
  {extra}
</defs>'''


def banner(p, mode):
    """A Material lock badge over the greeter's layered purple wallpaper."""
    light = mode == "light"
    ink = "#30164e" if light else "#f8f3ff"
    accent = "#7136a1" if light else "#d6afff"
    glow = "#d8b7ff" if light else "#502484"
    fold = "#c090fa" if light else "#864ec9"
    petals = "".join(f'<circle cx="0" cy="-71" r="40" transform="rotate({a})"/>' for a in range(0, 360, 30))
    return svg(1280, 336, f'''<defs>
  <clipPath id="frame"><rect width="1280" height="336" rx="36"/></clipPath>
  <radialGradient id="sky" cx=".81" cy=".38" r=".72">
    <stop stop-color="{glow}"/><stop offset="1" stop-color="{p["bg"]}"/>
  </radialGradient>
  <linearGradient id="fold" x2=".9" y2=".3">
    <stop stop-color="{p["bg"]}"/><stop offset="1" stop-color="{fold}"/>
  </linearGradient>
  <linearGradient id="badge" x2=".8" y2="1">
    <stop stop-color="#ecd7ff"/><stop offset="1" stop-color="#ac73ff"/>
  </linearGradient>
</defs>
<g clip-path="url(#frame)">
  <rect width="1280" height="336" fill="url(#sky)"/>
  <path d="M330 336C600 237 808 395 1055 158Q1210 5 1280 24V336Z" fill="url(#fold)"/>
  <path d="M0 296C315 384 522 223 807 290S1190 124 1280 136V336H0Z" fill="url(#fold)" opacity=".62"/>
  <path d="M520 336Q678 274 932 318T1280 229V336Z" fill="{p["bg"]}" opacity=".56"/>
  <g font-family="{FONT}">
    {flame(66, 52, 58, "#321651", "#d1aeff")}
    <text x="140" y="88" fill="{accent}" font-size="17" font-weight="700" letter-spacing="4">FLAMENCO SHELL</text>
    <text x="68" y="197" font-size="78" font-weight="bold" letter-spacing="-3" fill="{ink}">Flamenco <tspan fill="{accent}">Greeter</tspan></text>
    <text x="73" y="251" font-size="26" fill="{ink}">A Wayland login screen for greetd</text>
  </g>
  <g transform="translate(1026 166) rotate(-12)">
    <ellipse rx="194" ry="81" fill="none" stroke="{accent}" stroke-width="2" opacity=".65"/>
    <circle cx="-165" cy="43" r="7" fill="{accent}"/>
    <g fill="url(#badge)">
      <g fill="#cba4ff">{petals}</g>
      <circle r="91"/>
    </g>
    <path d="M-29 -5V-26A29 29 0 0 1 29 -26V-5" fill="none" stroke="#321651" stroke-width="13"/>
    <rect x="-46" y="-12" width="92" height="73" rx="20" fill="#321651"/>
    <path d="M0 18V34" stroke="#e6d1ff" stroke-width="12" stroke-linecap="round"/>
    <circle cy="17" r="10" fill="#e6d1ff"/>
  </g>
  <path fill="{ink}" d="M865 46Q865 69 842 69Q865 69 865 92Q865 69 888 69Q865 69 865 46M1178 205Q1178 235 1148 235Q1178 235 1178 265Q1178 235 1208 235Q1178 235 1178 205"/>
</g>''', "Flamenco Greeter — A Wayland login screen for greetd")


def flow(p, mode):
    """How a login works: four Material cards joined by arrows."""
    steps = [
        ("greetd", "starts flamenco-greeter", "as the greeter user"),
        ("Launcher", "loads your synced theme,", "keyboard and cursor"),
        ("niri", "a minimal session that", "runs the Quickshell UI"),
        ("Your desktop", "greetd launches the", "session you picked"),
    ]
    cw, ch, gap = 270, 132, 46
    W, H = len(steps) * cw + (len(steps) - 1) * gap, ch
    parts = [defs(p, mode)]
    for i, (title, l1, l2) in enumerate(steps):
        x = i * (cw + gap)
        accent = p["accent"] if i in (0, len(steps) - 1) else p["accent2"] if i == 1 else p["accent3"]
        parts.append(f'''<g transform="translate({x} 0)">
  <rect x=".5" y=".5" width="{cw - 1}" height="{ch - 1}" rx="24" fill="{p["surface"]}" stroke="{p["border"]}"/>
  <circle cx="40" cy="40" r="18" fill="{accent}"/>
  <text x="40" y="46" text-anchor="middle" font-family="{FONT}" font-size="16" font-weight="800" fill="{p["onAccent"] if accent == p["accent"] else p["bg"]}">{i + 1}</text>
  <text x="70" y="47" font-family="{FONT}" font-size="20" font-weight="700" fill="{p["text"]}">{escape(title)}</text>
  <text x="24" y="88" font-family="{FONT}" font-size="15" fill="{p["textDim"]}">{escape(l1)}</text>
  <text x="24" y="110" font-family="{FONT}" font-size="15" fill="{p["textDim"]}">{escape(l2)}</text>
</g>''')
        if i < len(steps) - 1:
            ax = x + cw + 8
            parts.append(f'<path d="M{ax} {ch / 2} h{gap - 22} m-8 -7 l8 7 l-8 7" fill="none" stroke="{p["textDim"]}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>')
    return svg(W, H, "\n".join(parts), "How a login works: greetd, the launcher, niri, your desktop")


def wallpaper(p, mode, label):
    """A soft abstract wallpaper in a palette's colors (the greeter blurs it further)."""
    W, H = 1920, 1200
    o = 1 if mode == "dark" else 0.75
    return svg(W, H, f'''<defs>
  <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="{p["surfaceHigh"]}"/><stop offset="1" stop-color="{p["bg"]}"/>
  </linearGradient>
  <filter id="blur" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="90"/></filter>
</defs>
<rect width="{W}" height="{H}" fill="url(#bg)"/>
<g filter="url(#blur)">
  <circle cx="1460" cy="260" r="420" fill="{p["accent"]}" opacity="{.75 * o}"/>
  <circle cx="380" cy="980" r="460" fill="{p["accent2"]}" opacity="{.6 * o}"/>
  <circle cx="900" cy="520" r="300" fill="{p["accent3"]}" opacity="{.55 * o}"/>
  <ellipse cx="1700" cy="1100" rx="520" ry="240" fill="{p["accent3"]}" opacity="{.45 * o}"/>
  <ellipse cx="200" cy="120" rx="420" ry="220" fill="{p["accent"]}" opacity="{.35 * o}"/>
</g>
<path d="M0 860 C 420 700, 760 1040, 1180 860 S 1720 640, 1920 760 L1920 1200 L0 1200 Z" fill="{p["bg"]}" opacity=".35"/>
<path d="M0 960 C 480 820, 820 1120, 1260 960 S 1760 780, 1920 880 L1920 1200 L0 1200 Z" fill="{p["bg"]}" opacity=".35"/>''',
               f"{label} wallpaper ({mode})")


def main():
    names, labels, schemes = load_palettes()
    if len(sys.argv) > 1 and sys.argv[1] == "wallpapers":
        out = Path(sys.argv[2] if len(sys.argv) > 2 else ROOT / "docs/wallpapers")
        out.mkdir(parents=True, exist_ok=True)
        for n in names:
            for mode in ("dark", "light"):
                (out / f"{n}-{mode}.svg").write_text(wallpaper(schemes[n][mode], mode, labels.get(n, n)))
        print(f"wrote {len(names) * 2} wallpapers to {out}")
        return
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "docs/assets"
    out.mkdir(parents=True, exist_ok=True)
    for mode in ("dark", "light"):
        p = schemes["flamenco"][mode]
        (out / f"banner-{mode}.svg").write_text(banner(schemes.get("noir", schemes["flamenco"])[mode], mode))
        (out / f"flow-{mode}.svg").write_text(flow(p, mode))
    print(f"wrote banners and diagrams to {out}")


if __name__ == "__main__":
    main()
