#!/usr/bin/env python3
"""Build the "Fedora Mac" navy variant of the installed WhiteSur dark themes.

WhiteSur dark is neutral grey with a macOS-blue accent. This recolours a copy of it:
greys become the navy of the Konsole profile and wallpaper, blues become Fedora blue.
The WhiteSur originals are only read, never changed. Everything lands in your home folder:

  colour scheme   ~/.local/share/color-schemes/FedoraMac.colors
  Plasma style    ~/.local/share/plasma/desktoptheme/FedoraMac-dark
  window borders  ~/.local/share/aurorae/themes/FedoraMac-dark
  Qt apps         ~/.config/Kvantum/FedoraMac
  GTK 2/3 apps    ~/.themes/FedoraMac-Dark
  GTK 4 apps      ~/.themes/FedoraMac-Dark/libadwaita  (apply-blue.sh copies it to ~/.config/gtk-4.0)
"""
import colorsys, functools, gzip, io, re, shutil, subprocess, sys, tempfile
from pathlib import Path
from PIL import Image

HOME = Path.home()
SHARE = HOME / ".local/share"

# grey level -> navy (0x24 is WhiteSur's window background, #161925 is Konsole's)
RAMP = [(0x00, (0, 0, 0)), (0x1a, (15, 18, 28)), (0x24, (22, 25, 37)), (0x36, (31, 36, 54)),
        (0x42, (38, 44, 66)), (0x4d, (44, 51, 76)), (0x65, (54, 64, 94)), (0x80, (86, 96, 126)),
        (0xa0, (138, 148, 174)), (0xc8, (196, 203, 217)), (0xdf, (221, 227, 238)), (0xff, (255, 255, 255))]


@functools.lru_cache(None)
def remap(r, g, b):
    if max(r, g, b) - min(r, g, b) <= 12:
        v = round(0.3 * r + 0.59 * g + 0.11 * b)
        for (a, ca), (z, cz) in zip(RAMP, RAMP[1:]):
            if a <= v <= z:
                t = (v - a) / (z - a)
                return tuple(round(x + (y - x) * t) for x, y in zip(ca, cz))
    h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    if 200 <= h * 360 <= 242 and s > 0.5:
        return tuple(round(c * 255) for c in colorsys.hls_to_rgb(215 / 360, l * 0.96, s * 0.54))
    return r, g, b


HEX = re.compile(r"#([0-9a-fA-F]{6})(?=[0-9a-fA-F]{2}\b|\b)")
RGBA = re.compile(r"(rgba?\(\s*)(\d+)(\s*,\s*)(\d+)(\s*,\s*)(\d+)")


def recolour(text):
    text = HEX.sub(lambda m: "#%02x%02x%02x" % remap(*bytes.fromhex(m[1])), text)
    return RGBA.sub(lambda m: "{}{}{}{}{}{}".format(
        m[1], (c := remap(int(m[2]), int(m[4]), int(m[6])))[0], m[3], c[1], m[5], c[2]), text)


def recolour_png(data):
    im = Image.open(io.BytesIO(data)).convert("RGBA")
    px = [tuple(p) for p in zip(*[iter(im.tobytes())] * 4)]
    im.putdata([(*remap(*p[:3]), p[3]) if p[3] else p for p in px])
    out = io.BytesIO(); im.save(out, "PNG"); return out.getvalue()


def recolour_file(p):
    if p.suffix == ".png":
        p.write_bytes(recolour_png(p.read_bytes()))
    elif p.suffix == ".svgz":
        raw = p.read_bytes()
        text = (gzip.decompress(raw) if raw[:2] == b"\x1f\x8b" else raw).decode()
        p.write_bytes(gzip.compress(recolour(text).encode(), mtime=0))
    elif p.suffix in (".svg", ".css", ".kvconfig", ".rc") or p.name == "gtkrc":
        p.write_text(recolour(p.read_text()))


def scheme(text):
    """KDE .colors file: comma triples, plus readable link and status colours."""
    fixed = {"ForegroundActive": "125,190,240", "ForegroundLink": "125,190,240",
             "ForegroundVisited": "175,150,240", "ForegroundNegative": "255,95,87",
             "ForegroundNeutral": "254,188,46", "ForegroundPositive": "40,200,64",
             "DecorationFocus": "81,162,218", "DecorationHover": "81,162,218"}
    out, section = [], ""
    for line in text.splitlines():
        if line.startswith("["):
            section = line
        key, eq, val = line.partition("=")
        if re.fullmatch(r"\d+,\d+,\d+", val.strip()):
            val = ",".join(map(str, remap(*map(int, val.split(",")))))
            if key in fixed and "Selection" not in section:
                val = fixed[key]
        elif key.startswith("Name") or key == "ColorScheme":
            val = "FedoraMac" if key != "Name" else "Fedora Mac"
        out.append(key + eq + val)
    return "\n".join(out) + "\n"


def fresh_copy(src, dst):
    if not src.exists():
        sys.exit(f"{src} is missing: run install.sh first (it installs WhiteSur)")
    shutil.rmtree(dst, ignore_errors=True)
    shutil.copytree(src, dst)
    return [p for p in dst.rglob("*") if p.is_file() and not p.is_symlink()]


def rename(p, *pairs):
    text = p.read_text()
    for a, b in pairs:
        text = text.replace(a, b)
    p.write_text(text)


def main():
    schemes = SHARE / "color-schemes"
    (schemes / "FedoraMac.colors").write_text(scheme((schemes / "WhiteSurDark.colors").read_text()))

    dt = SHARE / "plasma/desktoptheme"
    for p in fresh_copy(dt / "WhiteSur-dark", dt / "FedoraMac-dark"):
        recolour_file(p)
    dst = dt / "FedoraMac-dark"
    (dst / "colors").write_text(scheme((dst / "colors").read_text()))
    rename(dst / "metadata.json", ("WhiteSur-dark", "FedoraMac-dark"), ("WhiteSur dark by", "WhiteSur dark in Fedora blue, based on the theme by"))
    if (dst / "metadata.desktop").exists():
        rename(dst / "metadata.desktop", ("WhiteSur-dark", "FedoraMac-dark"))

    au = SHARE / "aurorae/themes"
    for p in fresh_copy(au / "WhiteSur-dark", au / "FedoraMac-dark"):
        recolour_file(p)
    dst = au / "FedoraMac-dark"
    (dst / "WhiteSur-darkrc").rename(dst / "FedoraMac-darkrc")
    for f in ("metadata.json", "metadata.desktop"):
        rename(dst / f, ("WhiteSur-dark", "FedoraMac-dark"))
    rc = dst / "FedoraMac-darkrc"
    rc.write_text(re.sub(r"^(Active|Inactive)TextColor=.*$",
                         lambda m: m[1] + "TextColor=" + ("224,230,240" if m[1] == "Active" else "125,133,151"),
                         rc.read_text(), flags=re.M))

    kv = HOME / ".config/Kvantum"
    dst = kv / "FedoraMac"; dst.mkdir(parents=True, exist_ok=True)
    svg = recolour((kv / "WhiteSur/WhiteSurDark.svg").read_text())
    # selected rows in lists and sidebars: accent blue instead of see-through white
    def selected(m):
        if not re.search(r'id="itemview-(toggled|pressed)', m[0]):
            return m[0]
        return re.sub(r"opacity:0\.\d+;fill:#ffffff", "opacity:0.6;fill:#3c6eb4", m[0])
    (dst / "FedoraMac.svg").write_text(re.sub(r"<(?:path|rect|circle)\b[^>]*>", selected, svg))
    conf = recolour((kv / "WhiteSur/WhiteSurDark.kvconfig").read_text())
    # WhiteSur's pale highlight gives white-on-pale selections; use the accent instead
    conf = re.sub(r"^(inactive\.)?highlight\.color=.*$", lambda m: (m[1] or "") + "highlight.color=" + ("#294172" if m[1] else "#3c6eb4"), conf, flags=re.M)
    conf = re.sub(r"^link\.color=.*$", "link.color=#7dbef0", conf, flags=re.M)
    conf = re.sub(r"^link\.visited\.color=.*$", "link.visited.color=#af96f0", conf, flags=re.M)
    (dst / "FedoraMac.kvconfig").write_text(conf)

    themes = HOME / ".themes"
    dst = themes / "FedoraMac-Dark"
    for p in fresh_copy(themes / "WhiteSur-Dark", dst):
        if "gtk-2.0" in p.parts:
            recolour_file(p)
    rename(dst / "index.theme", ("WhiteSur-Dark", "FedoraMac-Dark"))
    for ver in ("gtk-3.0", "gtk-4.0"):
        res = dst / ver / "gtk.gresource"
        base = "/org/gnome/theme/"
        with tempfile.TemporaryDirectory() as t:
            t = Path(t); names = subprocess.check_output(["gresource", "list", res], text=True).split()
            for n in names:
                f = t / n.removeprefix(base); f.parent.mkdir(parents=True, exist_ok=True)
                f.write_bytes(subprocess.check_output(["gresource", "extract", res, n]))
                recolour_file(f)
            xml = "".join(f"<file>{n.removeprefix(base)}</file>" for n in names)
            (t / "t.xml").write_text(f'<gresources><gresource prefix="{base.rstrip("/")}">{xml}</gresource></gresources>')
            subprocess.run(["glib-compile-resources", "--sourcedir", t, "--target", res, t / "t.xml"], check=True)
            if ver == "gtk-4.0":
                (t / "t.xml").unlink()
                shutil.copytree(t, dst / "libadwaita")
                shutil.copy(dst / "libadwaita/gtk.css", dst / "libadwaita/gtk-dark.css")
    print("built the FedoraMac navy themes")


main()
