"""Generate PocketBook desktop files in a new staging directory."""

import json
import sys
from pathlib import Path

source, output = map(Path, sys.argv[1:])
view = json.loads((source / "view.json").read_bytes())
bar = json.loads((source / "apps.json").read_bytes())
entry = view["applications"].setdefault(
    "U_kaft",
    {
        "path": "/mnt/ext1/applications/kaft.app",
        "title": "Kaft",
    },
)
if entry["path"] != "/mnt/ext1/applications/kaft.app":
    raise SystemExit("Unexpected Kaft launcher")
entry["icon"] = "/mnt/ext1/applications/icons/desktop_app_kaft.bmp"
entry["focused_icon"] = "/mnt/ext1/applications/icons/desktop_app_kaft_f.bmp"
(group,) = [
    g
    for g in view["view"]["groups"]
    if "U_koreader" in g["apps"] or "U_kaft" in g["apps"]
]
if "U_kaft" not in group["apps"]:
    group["apps"].insert(group["apps"].index("U_koreader"), "U_kaft")
view["applications"].pop("U_koreader", None)
group["apps"] = [app for app in group["apps"] if app != "U_koreader"]
(slot,) = [a for a in bar["applications"] if a["id"] in ("U_koreader", "U_kaft")]
slot["id"] = "U_kaft"
output.mkdir(parents=True, exist_ok=False)
for name, data in [("view", view), ("apps", bar)]:
    (output / (name + ".json")).write_text(
        json.dumps(data, ensure_ascii=False, indent=4) + "\n"
    )
