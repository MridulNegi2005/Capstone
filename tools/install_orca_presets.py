"""Install the Braillix Kobra 2 Neo presets into OrcaSlicer on this PC.

Copies the profiles in printing/orca/kobra_2_neo into
%APPDATA%/OrcaSlicer/user/default as three user presets that inherit the stock
Anycubic Kobra 2 Neo printer. Close OrcaSlicer first; it reads presets at start.
"""
from pathlib import Path
import json, os

R = Path(__file__).resolve().parents[1] / "printing/orca/kobra_2_neo"
U = Path(os.environ["APPDATA"]) / "OrcaSlicer/user/default"
PRINTER, FILAMENT, PROCESS = "Braillix Kobra 2 Neo", "Numakers PETG-HS (Braillix)", "Braillix 0.2 PETG-HS"

def load(name):
    return json.loads((R / name).read_text(encoding="utf-8"))

def write(kind, data):
    (U / kind).mkdir(parents=True, exist_ok=True)
    p = U / kind / f"{data['name']}.json"
    p.write_text(json.dumps(data, indent=4, ensure_ascii=False), encoding="utf-8")
    print("wrote", p)

m = load("machine_kobra_2_neo.json")
m.update(name=PRINTER, printer_settings_id=PRINTER, inherits="Anycubic Kobra 2 Neo 0.4 nozzle", **{"from": "User"})
m.pop("setting_id", None)
m.update(host_type="octoprint", print_host="http://127.0.0.1:5001")   # OctoPrint on this laptop
old = U / "machine" / f"{PRINTER}.json"
if old.exists():                       # keep the API key the user entered; it never goes in the repo
    prev = json.loads(old.read_text(encoding="utf-8"))
    for k in ("print_host", "printhost_apikey", "print_host_webui", "printhost_cafile"):
        if prev.get(k):
            m[k] = prev[k]
write("machine", m)

f = load("filament_numakers_petg_hs.json")
f.update(name=FILAMENT, filament_settings_id=[FILAMENT], compatible_printers=[PRINTER], inherits="", **{"from": "User"})
write("filament", f)

p = load("process_petg_hs.json")
p.update(name=PROCESS, print_settings_id=PROCESS, compatible_printers=[PRINTER], inherits="", **{"from": "User"})
write("process", p)
