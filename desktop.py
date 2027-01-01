"""Generate PocketBook desktop files in a new staging directory."""
import json
import sys
from pathlib import Path

source, output = map(Path, sys.argv[1:])
view = json.loads((source / "view.json").read_bytes())
bar = json.loads((source / "apps.json").read_bytes())
if "U_kaft" in view["applications"]:
    raise SystemExit("Kaft already has a desktop entry. Review it before changing the panel.")
view["applications"]["U_kaft"] = {"path": "/mnt/ext1/applications/kaft.app", "title": "Kaft"}
group, = [g for g in view["view"]["groups"] if "U_koreader" in g["apps"]]
group["apps"].insert(group["apps"].index("U_koreader"), "U_kaft")
slot, = [a for a in bar["applications"] if a["id"] == "U_koreader"]
slot["id"] = "U_kaft"
output.mkdir(parents=True, exist_ok=False)
for name, data in [("view", view), ("apps", bar)]:
    (output / (name + ".json")).write_text(json.dumps(data, ensure_ascii=False, indent=4) + "\n")
