#!/usr/bin/env bash
# Bundle the .css files into one Stylus import (Manage > Backup > Import).
cd "$(dirname "$0")"
python3 - <<'PY'
import json, time
styles = [
    ("Fedora Mac · YouTube Music", "youtube-music.css", "music.youtube.com"),
    ("Fedora Mac · YouTube",       "youtube.css",       "www.youtube.com"),
    ("Fedora Mac · Canva",         "canva.css",         "www.canva.com"),
    ("Fedora Mac · Stylus",        "stylus.css",        None),
]
STYLUS = "chrome-extension://clngdbkpkpeebahjckkjfobafhncgmne/"
out = []
for i, (name, f, domain) in enumerate(styles, 1):
    out.append({
        "id": i, "name": name, "enabled": True, "updateUrl": None,
        "installDate": int(time.time() * 1000),
        "sections": [{"code": open(f).read(), **({"domains": [domain]} if domain else {"urlPrefixes": [STYLUS]})}],
    })
json.dump(out, open("fedora-mac-stylus.json", "w"), indent=1, ensure_ascii=False)
print("wrote fedora-mac-stylus.json")
PY
