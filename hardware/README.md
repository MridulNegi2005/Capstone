# Braillix final hardware

This folder holds the final design of one Braillix cell and its brain pod. The
`stl/` folders hold the printable meshes. The `scad/` folder holds the OpenSCAD
source of each part. GitHub shows each STL file as a 3D preview.

## Parts for one cell

### PETG parts (FDM, `stl/petg/`)

| File | Qty | Part |
|---|---|---|
| `outer_box_v2.stl` | 1 | Enclosure of the cell |
| `electronics_sled_v2.stl` | 1 | Carrier for the MCP23017 and the ULN2003 boards |
| `pogo_yoke_v2.stl` | 1 | Spring holder that presses the pogo connector into the box wall |
| `yoke_frame_v2.stl` | 1 | Frame that holds the yoke and the hall sensor |
| `base_plate.stl` | 1 | Plate that holds the motor and the cam |
| `top_plate.stl` | 1 | Reading surface |
| `comb.stl` | 1 | Guide for the arm feet. Print it upside down, as the file is laid out. |
| `finger_sheet.stl` | 1 | Return springs for the six arms, 0.80 mm thick |
| `hall_retainer.stl` | 1 | Holder for the hall sensor |

### Resin parts (SLA, `stl/resin/`)

| File | Qty | Part |
|---|---|---|
| `cam.stl` | 1 | Cam disc with six tracks and 64 slices |
| `arm_1.stl` to `arm_6.stl` | 1 each | The six arms. Each arm lifts one dot. |
| `dot_tile.stl` | 1 | Tile with the six dot holes |

### Brain pod

| File | Qty | Part |
|---|---|---|
| `stl/petg/brain_pod_shell.stl` | 1 | Pod body for the ESP32 |
| `stl/petg/brain_pod_lid.stl` | 1 | Pod lid |
| `stl/petg/brain_pod_switch_bar.stl` | 1 | Bar that holds the three buttons |
| `stl/resin/nav_button_prev.stl`, `_select.stl`, `_next.stl` | 1 each | Button caps |

## Print settings (PETG)

- Printer: Anycubic Kobra 2 Neo, 0.4 mm nozzle, 0.2 mm layers.
- Walls: 5. Top and bottom layers: 6. Infill: 40 % crosshatch.
- Thin parts, such as the finger sheet, come out fully solid with these settings.

## Source

- `scad/mech_layout.scad` holds the shared dimensions of the FDM parts.
- `scad/v2/` holds the box, the sled and the yoke. `electronics_sled_v2.scad`
  makes the sled and the yoke frame.
- The resin parts import exact meshes from `assets/`, so that a new order matches
  the parts already made.
- Open a `.scad` file in the OpenSCAD nightly build and export it as STL.
