// =========================================================
// ESP32 BRAIN POD — Shared Parameters & Base Modules
// Revision 3.0 — Matching Brick + Horizontal Socket Mount
// Updated 2026-05-31
//
// Pod now shares the cell's docking face (68 wide × 58 tall)
// so the chain looks like a uniform row of bricks.
//
// Owned ESP32 USB-C DevKit (30-pin, ~51.5×28mm family) mounts HORIZONTALLY
// on two 1×15 female header strips — plug-and-play, no soldering.
//
// include <esp32_pod_params.scad>
// =========================================================

include <stack_options.scad>
include <dock_interface.scad>

// --- POD SHELL DIMENSIONS ---
// v7.5: 64 -> 68. The 51.5mm board offset +4mm in X spanned x = -21.75..+29.75
// inside a cavity that ended at +28 — a 1.75mm interference, so the DevKit
// physically would not go in. 68 makes the internal cavity 60 (+/-30) and, as a
// bonus, makes the pod a 68x68x58 cube exactly matching a cell, so the docked
// chain really is a uniform row of bricks. The +X dock face is unchanged.
pod_length = 68;     // X — depth (USB end to dock end)
pod_width = 68;     // Y — matches cell shell_width for uniform chain look
// v8.5: 58 -> 44, following the cell. The pod was never full - floor 3, wire tail
// 5, header 8.5, board 1.6, tallest component ~4, clearance 3 and a 4mm lid come to
// about 29mm. At 44 there is still 15mm spare.
pod_height       = 58 + stack_repair_raise;   // Z: same as the cell (box walls 54 + top plate 4). Board, switches and dock heights are absolute, so they do not move.
pod_wall         = 4;      // Wall thickness
pod_floor        = 3;      // Floor thickness
pod_fillet       = 3.0;    // Outer corner radius — matches cell (was 2.0)

lid_h            = pod_wall;   // 4mm lid

// Internal cavity
pod_int_length   = pod_length - 2 * pod_wall;  // 56mm
pod_int_width = pod_width - 2 * pod_wall;  // 60mm

// --- ESP32 DEVKIT V1 MOUNTING (horizontal on female header sockets) ---
// Board: ~51.5 × 28mm, 15 pins/side, measured pin-row pitch 25.6mm (M21)
// Two 1×15 female header strips sit in printed channels on the floor.
// DevKit's male pins plug straight down — zero soldering, fully removable.
devkit_length    = 51.8;   // MEASURED 2026-11-19 (board only; the USB-C sticks out 1.7 more, 53.5 in all)
devkit_width     = 28.5;   // MEASURED 2026-11-19
devkit_usb_proud = 1.7;    // USB-C past the board end, at the -X end
devkit_pins_usb_end = 8.0; // MEASURED: board edge to the end of the pin rows, USB end
devkit_pins_far_end = 5.3; // MEASURED: the same at the other end

// M18: 15 pins per side / 30 total. M21: 25.6mm centre-to-centre on the owned
// USB-C board. This is close to the nominal 1.0" (25.4mm) family, but the owned
// reading controls the printed socket-channel locations.
hdr_row_pitch    = 25.6;   // MEASURED (M21) — pin-row centre-to-centre
hdr_strip_w      = 2.7;    // Female header strip body width
hdr_strip_h      = 8.5;    // Female header strip body height (board sits at floor+8.5)
hdr_strip_len    = 40.0;   // 15-pin strip length (~15×2.54=38.1, round up)
hdr_tail_space   = 5.0;    // prewired lower-tail/solder/wire service space
hdr_body_bottom_z = pod_floor + hdr_tail_space; // raised socket-body seat at z=8
hdr_cradle_w     = 3.2;    // 2.7mm body + 0.5mm lateral clearance
hdr_cradle_len   = 40.4;   // 40.0mm body + 0.4mm end clearance

// Board position: centred in Y, biased toward the -X/USB wall.
// v7.5: +4 -> -2. Pushing the board TOWARD the USB wall shortens how far the plug
// has to reach inboard to seat (was 6.25mm, now 2.25mm), and still leaves 6.25mm
// at the +X end for the pogo/dock wiring.
//   board spans x = -2 +/- 25.75 = -27.75 .. +23.75, inside a +/-30 cavity.
devkit_x_offset  = -1;     // 2026-11-19: -2 -> -1, so the -X snap hook has room to bend out past the USB end

// --- BOARD HOLDER (no header strips: the DevKit's own pins point down, free for Dupont plugs) ---
// Four corner supports carry the board ends (the pin rows stop 8.0 and 5.3 mm short of the
// ends; the supports are 3.0 long). Two snap hooks per end hold it down. Board underside at 28: 2.5 pin spacer + 14
// Dupont housing + 8.5 mm to bend the wires above the floor.
board_hold_under = 28;
board_end_rest   = 3.0;    // support length under each board end
board_hook_y     = [10.5, 14.5];   // hooks, supports and stops sit at |y| 10.5..14.5 (clear of the module and the dock window)
board_hook_t     = 1.6;    // hook arm thickness (bends out when the board goes in)
board_hook_lip   = 0.7;    // lip over the board edge
board_side_gap   = 0.3;

// --- OWNED PANEL DC JACK (through the LID) ---
// Measured 2026-11-19: thread 11.5 (outside of the thread), front flange 14.0 x 1.8. The flange sits in a
// recess, flush with the lid top (58, level with the cell top plate). The lid is
// 2.2 mm under the flange; the hex nut tightens on the flat lid underside.
power_jack_hole     = 12.0;  // 11.5 thread + 0.5 (FDM holes print about 0.3 small)
power_jack_flange_d = 14.6;  // 14.0 flange + 0.6
power_jack_flange_h = 1.8;   // flange thickness: flush, 9 x 0.2 layers
power_jack_nut_d    = 19.0;  // turning room kept clear inside the pod (nut <= 18 across corners)
power_cable_x       = -20;
power_cable_y       = 20;    // inner wall at 30: 30 - 20 = 10 > 9
// --- USB CUTOUT (-X end wall) ---
// v7.5: the old usb_z had an arithmetic bug — it ignored hdr_channel_depth. The
// header strips are RECESSED 1mm into the floor, so the board underside sits at
// pod_floor + hdr_strip_h - hdr_channel_depth = 10.5, not 11.5. The cutout was
// therefore ~2mm too high and only ~0.5mm of it overlapped the actual socket;
// the port was effectively behind solid wall.
// Service opening is intentionally larger than the USB-C shell so common cable
// overmoulds can reach the socket 2.25mm inboard. Keep the existing 9mm height:
// reducing it to 7mm would regress the cable-body clearance fixed in v7.5.
usb_w            = 14;     // Fixed service envelope; measure only unusually large cables
usb_h            = 12;     // conservative service envelope, z=14..26
board_under_z    = board_hold_under;
usb_z            = 14;

// --- POGO INTERFACE (+X dock wall) ---
// Matches cell ±X pogo window exactly
pogo_pad_w       = dock_receiver_w;
pogo_pad_h       = dock_receiver_h;
pogo_z_from_bot  = dock_center_z;

// --- MAGNET POCKETS (+X dock wall) ---
// v6.1: real magnets are 8mm dia × 1mm thick (was 3×2). 2 per face at y=±14,
// matching the cell exactly so docked magnets align. Teardrop tops (FDM).
// Cell -X face = N/S; pod +X face = S/N → attract, repel reversed
mag_dia          = dock_mag_dia;  // v8.6: shared, see dock_interface.scad
mag_depth        = 1.2;   // 1mm magnet + glue gap (4mm wall keeps 2.8mm)
// v8.9: follows the cell - the wider pogo window pushed these outboard.
mag_y_positions  = [-dock_mag_y, dock_mag_y];
// Dock features stay at the same absolute height when Option A adds headroom.
// v8.6: WAS 29 AND WRONG. The comment said "matches cell" and stopped being true
// the moment the cell dropped 14mm; the two magnet rings were 15.5mm apart.
mag_z            = dock_mag_z;    // 13.5, derived - do not hand-copy this

// --- WIFI ANTENNA GRILLE (+X end, near dock) ---
antenna_wall     = 1.5;
antenna_slot_w   = 3;      // v6.1: 2→3mm (2mm slots fused on the fit-test printer)
antenna_slot_h   = 8;
antenna_slot_count = 3;

// --- WIRE TIE POST ---
tie_post_dia     = 4;
tie_post_h       = 10;
tie_slot_w       = 1.6;   // normal mini zip-tie thickness + print clearance
tie_slot_h       = 3.2;   // normal mini zip-tie width + print clearance
power_tie_x      = power_cable_x;
power_tie_y      = pod_int_width/2 - 4;

// --- NAVIGATION BUTTONS (front face, -Y wall) ---
// 3 captive resin buttons: Previous (<), Select (O), Next (>).
// The flange sits INSIDE the wall: the wall stops the button coming out, the switch
// behind it stops it falling in. The body is D-shaped in a D-shaped hole, so the
// arrows cannot turn. Fit the button from inside, then drop the switch in behind it.
nav_body_dia     = 6.4;    // resin, through the wall
nav_body_flat    = 2.6;    // flat on the underside, this far below the axis
nav_hole_dia     = 7.0;    // PETG; still clears the body if printed 0.3 small
nav_hole_flat    = 2.9;
nav_flange_dia   = 10.0;   // inside the wall
nav_flange_h     = 1.2;
nav_proud        = 2.5;    // body length outside the wall
nav_plunger_gap  = 0.15;   // flange back face to the switch plunger tip
nav_z            = 58 * 0.42;  // ~24.4mm; keep switch/USB wiring geometry stable
nav_x_positions  = [-14, 0, 14];   // 2026-11-19: was +/-20; +/-14 leaves room for the switch-bar rails and the corner screw posts

// --- SWITCH BAR (separate PETG part, slides down two rails behind the buttons) ---
// Owned switch: 6x6 tactile, 5 mm tall (body 3.5 + plunger 1.5), 4 legs at 6.5 x 4.5.
// Fit order: buttons through the wall from inside, switches pushed into the bar,
// wires soldered on the legs behind the bar, then the bar slides down to the floor.
sw_body          = 6.3;    // pocket for the 6.0 body (PETG holes print about 0.2 small)
sw_body_d        = 3.5;    // body depth, plunger excluded
sw_plunger       = 1.5;
sw_leg_x         = 3.25;   // legs at x = +/-3.25 (6.5 apart), pointing back through the bar
bar_back_t       = 1.6;
bar_half         = 21;     // bar runs x = -21..21
bar_top_z        = pod_height - lid_h - 0.3;   // full height: the lid stops the bar from lifting out
rail_top_z       = nav_z + 7;   // rails only need to carry the press force near the switches
rail_in_x        = 19.3;   // rail inner face: 0.3 clear of the d10 flange at x = 14
bar_fit          = 0.2;    // slot clearance on every side
pod_y_in         = -pod_width/2 + pod_wall;                                // inner face of the front wall
bar_y0           = pod_y_in + nav_flange_h + nav_plunger_gap + sw_plunger;  // bar front = switch body front
bar_y1           = bar_y0 + sw_body_d + 0.1 + bar_back_t;                  // bar back

// --- LID SCREWS: three corner posts (the -X/+Y corner holds the DC jack nut) ---
// Each post is a full-height column from the floor, merged into both walls, with a
// round M2.5 brass insert bore at the top.
lid_screw_xy     = [[26.5, 26.5], [26.5, -26.5], [-26.5, -26.5]];
lid_post_d       = 7.0;
lid_screw_d      = 2.9;    // M2.5 clearance in the lid
lid_boss_tap     = 2.5;    // pilot below the insert, for the screw tip
insert_m2_dia    = 3.5;    // M2.5 heat-set insert (measure yours: typical 3.5-3.6)
insert_m2_depth  = 5.5;    // insert length + 0.5

$fn = 60;

// --- SHARED BASE MODULE ---

// teardrop_magnet_pocket() moved to dock_interface.scad in v8.9. This file used
// to carry its own copy, which is why the apex fix had to be made twice.


module pod_rounded_box(l, w, h, r) {
    hull() {
        translate([-l/2 + r, -w/2 + r, 0]) cylinder(r=r, h=h);
        translate([ l/2 - r, -w/2 + r, 0]) cylinder(r=r, h=h);
        translate([-l/2 + r,  w/2 - r, 0]) cylinder(r=r, h=h);
        translate([ l/2 - r,  w/2 - r, 0]) cylinder(r=r, h=h);
    }
}
