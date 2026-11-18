"""One PETG test set of the resin parts, for fit checks while the resin order is late.

Writes printing/gcode/9_resin_parts_in_petg.gcode and printing/projects/9_resin_parts_in_petg.3mf:
1 cam, arms 1-6, 1 dot tile and the 3 nav buttons, at 0.1 mm layers (first layer 0.2).
FDM changes, none of them in the resin files:
- arms: the 0.6 mm stub of flange and dot under the 1 mm slab is cut off, so the slab lies flat;
- dot tile: upside down, flange on the bed;
- cam: as in use (tracks up); supports under the disc, and in the magnet pocket.
"""
from pathlib import Path
import json, subprocess, tempfile, shutil, trimesh, numpy as np

R = Path(__file__).resolve().parents[1]
K, RES = R / "printing/orca/kobra_2_neo", R / "order/resin"
ORCA = "C:/Program Files/OrcaSlicer/orca-slicer.exe"
PR, FI, PC = "Braillix Kobra 2 Neo", "Numakers PETG-HS (Braillix)", "Braillix 0.1 PETG-HS fine parts"
T = Path(tempfile.mkdtemp())

def named(src, dst, **kw):
    d = json.loads((K / src).read_text(encoding="utf-8")); d.update(kw)
    (T / dst).write_text(json.dumps(d), encoding="utf-8")
named("machine_kobra_2_neo.json", "m.json", name=PR, printer_settings_id=PR)
named("filament_numakers_petg_hs.json", "f.json", name=FI, filament_settings_id=[FI], compatible_printers=[PR])
named("process_petg_hs.json", "p.json", name=PC, print_settings_id=PC, compatible_printers=[PR],
      layer_height="0.1", initial_layer_print_height="0.2", wall_loops="3", sparse_infill_density="100%",
      top_shell_layers="5", bottom_shell_layers="4", top_shell_thickness="0", bottom_shell_thickness="0",
      wall_generator="arachne", detect_thin_wall="1",
      enable_support="1", support_type="normal(auto)", support_on_build_plate_only="1",
      support_threshold_angle="40", support_top_z_distance="0.2", support_interface_top_layers="3",
      outer_wall_speed="25", inner_wall_speed="40", small_perimeter_speed="50%", top_surface_speed="25")

parts = []
cam = trimesh.load(RES / "cam.stl"); cam.export(T / "cam.stl"); parts.append(T / "cam.stl")
tile = trimesh.load(RES / "dot_tile.stl"); tile.apply_transform(trimesh.transformations.rotation_matrix(np.pi, [1, 0, 0]))
tile.export(T / "dot_tile.stl"); parts.append(T / "dot_tile.stl")
for i in range(1, 7):
    a = trimesh.load(RES / f"arm_{i}.stl"); a.apply_translation([0, 0, -a.bounds[0][2]])
    a = a.slice_plane([0, 0, 0.6], [0, 0, 1], cap=True); a.apply_translation([0, 0, -0.6])
    assert a.is_watertight, f"arm {i} cut is not closed"
    a.export(T / f"arm_{i}.stl"); parts.append(T / f"arm_{i}.stl")
for n in ("prev", "select", "next"):
    shutil.copy(RES / f"nav_button_{n}.stl", T / f"nav_button_{n}.stl"); parts.append(T / f"nav_button_{n}.stl")

def orca(*args):
    r = subprocess.run([ORCA, "--load-settings", f"{(T/'m.json').as_posix()};{(T/'p.json').as_posix()}",
                        "--load-filaments", (T / "f.json").as_posix(), "--arrange", "1", *args,
                        *[p.as_posix() for p in parts]], capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(f"OrcaSlicer failed ({r.returncode}): {r.stdout[-400:]} {r.stderr[-400:]}")

name = "9_resin_parts_in_petg"
orca("--export-3mf", (R / f"printing/projects/{name}.3mf").as_posix())
out = T / "g"; out.mkdir(); orca("--slice", "0", "--outputdir", out.as_posix())
dst = R / f"printing/gcode/{name}.gcode"; shutil.copy(out / "plate_1.gcode", dst)
g = dst.read_text(encoding="utf-8")
t = next((l.split("=")[1].strip() for l in g.splitlines() if "estimated printing time (normal mode)" in l), "?")
print(f"{dst.name}: {t}, support {';TYPE:Support' in g}, auto level {'G29' in g}")
