"""Rebuild every OrcaSlicer project (printing/projects/*.3mf) and the ready G-code
(printing/calibration/*.gcode) from the profiles in printing/orca/kobra_2_neo.
Every project is also sliced to printing/gcode/<project>.gcode for the SD card.
Run after changing a profile. Needs OrcaSlicer in its default install folder.
Pass project names to rebuild only those, e.g. 6_brain_pod_shell."""
from pathlib import Path
import json, subprocess, tempfile, shutil, sys

R = Path(__file__).resolve().parents[1]
K, PETG, CAL, PRJ = R / "printing/orca/kobra_2_neo", R / "order/petg", R / "printing/calibration", R / "printing/projects"
GC = R / "printing/gcode"
ORCA = "C:/Program Files/OrcaSlicer/orca-slicer.exe"
PR, FI, PC = "Braillix Kobra 2 Neo", "Numakers PETG-HS (Braillix)", "Braillix 0.2 PETG-HS"

T = Path(tempfile.mkdtemp())
def named(src, dst, **kw):
    d = json.loads((K / src).read_text(encoding="utf-8")); d.update(kw)
    (T / dst).write_text(json.dumps(d), encoding="utf-8")
named("machine_kobra_2_neo.json", "m.json", name=PR, printer_settings_id=PR)
named("filament_numakers_petg_hs.json", "f.json", name=FI, filament_settings_id=[FI], compatible_printers=[PR])
named("process_petg_hs.json", "p.json", name=PC, print_settings_id=PC, compatible_printers=[PR])

def orca(*args, stls):
    r = subprocess.run([ORCA, "--load-settings", f"{(T/'m.json').as_posix()};{(T/'p.json').as_posix()}",
                        "--load-filaments", (T / "f.json").as_posix(), "--arrange", "1", *args,
                        *[str(s) for s in stls]], capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(f"OrcaSlicer failed ({r.returncode}): {r.stdout[-400:]} {r.stderr[-400:]}")

PROJECTS = {"1_finger_sheets": ["finger_sheet_080_normal", "finger_sheet_100_stiff"],
            "1a_finger_sheet_080_only": ["finger_sheet_080_normal"],
            "2_hall_retainers": ["hall_retainer", "hall_retainer"], "3_base_plate": ["base_plate"],
            "4_top_plate": ["top_plate"], "5_box": ["box"], "6_brain_pod_shell": ["brain_pod_shell"],
            "7_brain_pod_lid_and_switch_bar": ["brain_pod_lid", "brain_pod_switch_bar"], "7a_brain_pod_switch_bar": ["brain_pod_switch_bar"], "8_comb": ["comb"], "8b_comb_loose": ["comb_loose"],
            "9_electronics_frame": ["electronics_frame"]}
def slice_to(stls, dst):
    out = Path(tempfile.mkdtemp(dir=T))
    orca("--slice", "0", "--outputdir", out.as_posix(), stls=stls)
    shutil.copy(out / "plate_1.gcode", dst)
    g = dst.read_text(encoding="utf-8")
    t = next((l.split("=")[1].strip() for l in g.splitlines() if "estimated printing time (normal mode)" in l), "?")
    print(f"gcode {dst.name}: {t}, skirt {';TYPE:Skirt' in g}, auto level {'G29' in g}")

ALL = {n: [PETG / f"{p}.stl" for p in parts] for n, parts in PROJECTS.items()}
ALL |= {"0_first_layer_test": [CAL / "first_layer_test.stl"], "0_test_cube": [CAL / "test_cube.stl"], "0b_foot_fit": [CAL / "foot_fit.stl"], "0c_foot_fit_v3": [CAL / "foot_fit_v3.stl"], "0d_foot_fit_v4": [CAL / "foot_fit_v4.stl"]}
V2 = R / "cad/stl/v2"   # box v2 design, not on the order yet
ALL |= {"v2_1_box": [V2 / "outer_box_v2.stl"], "v2_2_sled": [V2 / "electronics_sled_v2.stl"],
        "v2_3_pogo_yoke": [V2 / "pogo_yoke_v2.stl"],
        "v2_3a_pogo_yoke_one_side": [V2 / "pogo_yoke_v2_one.stl"],
        "v2_4_yoke_frame": [V2 / "yoke_frame_v2.stl"]}
ONLY = set(sys.argv[1:])
GC.mkdir(exist_ok=True)
for name, stls in ALL.items():
    if ONLY and name not in ONLY:
        continue
    orca("--export-3mf", (PRJ / f"{name}.3mf").as_posix(), stls=stls)
    slice_to(stls, GC / f"{name}.gcode")

GCODE = {"first_layer_test": [CAL / "first_layer_test.stl"], "test_cube": [CAL / "test_cube.stl"],
         "finger_sheet_080_and_hall_retainers": [PETG / "finger_sheet_080_normal.stl", PETG / "hall_retainer.stl", PETG / "hall_retainer.stl"]}
for name, stls in GCODE.items():
    if ONLY and name not in ONLY:
        continue
    slice_to(stls, CAL / f"{name}.gcode")
