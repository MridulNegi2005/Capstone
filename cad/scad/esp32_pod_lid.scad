// =========================================================
// COMPONENT: ESP32 BRAIN POD — Top Lid
// Revision 3.0 — Matching Brick
// Updated 2026-05-31
//
// PRINTABLE PART 2 of 2. Pair with esp32_pod_shell.scad.
//
// Three M2.5 screws into the shell corner posts (not the -X/+Y corner: DC jack).
// Panel DC jack (11.5 mm thread, 14 mm flange) in the lid, -X/+Y quarter.
//
// Print orientation: flat (face down).
// Material: PETG.
// =========================================================

include <esp32_pod_params.scad>

shell_h = pod_height - lid_h;

// --- OVER-CAP DIMENSIONS (v6.2) ---
// Lid is now an over-cap: X flush with pod outer (64, ±32 — NO skirt on ±X so the
// +X dock face stays flat), Y 70 (±35 = 1mm overhang each side) with a downward
// skirt on ±Y only. Underside at z=0, top at z=lid_h(4).
// v7.5: every one of these was a hard-coded number that happened to match
// pod_length=64 / pod_width=68. Lengthening the pod to 68 would have left them
// silently wrong. They are now derived, so the lid tracks the shell automatically.
lid_cap_x        = pod_length;            // 68 — flush, no overhang on dock faces
// v8.1: flush on all four sides (was pod_width + 2 with a ±Y skirt). Same reasoning
// as top_plate.scad — ±X had to stay flush for the dock face, so the lip only ran
// front/back and its skirt stopped short of the corners, leaving a stepped 1mm
// ledge. The two M2 screws locate the lid, so the skirt earned nothing.
lid_cap_y        = pod_width;             // 68 — flush, no overhang

// The old 11mm-deep guessed panel-jack cradle was removed. It made the slicer
// print the lid in mid-air with supports off and could not retain the owned pigtail.
// --- MODULES ---

// Over-cap body: X flush (±32), Y overhang (±35), rounded corners match pod fillet.
module lid_cap_body() {
    pod_rounded_box(lid_cap_x, lid_cap_y, lid_h, pod_fillet);
}

// v8.1: yy_skirt() removed — the lid is flush on all four sides now.

module power_jack_hole() {
    translate([power_cable_x, power_cable_y, -1]) cylinder(d=power_jack_hole, h=lid_h + 2, $fn=48);
    translate([power_cable_x, power_cable_y, lid_h - power_jack_flange_h]) cylinder(d=power_jack_flange_d, h=power_jack_flange_h + 1, $fn=48);
}
module lid_screw_holes() {
    // three M2.5 clearance holes over the shell corner posts
    for (p = lid_screw_xy) translate([p[0], p[1], -1]) cylinder(d = lid_screw_d, h = lid_h + 2, $fn = 32);
}

// --- TACTILE MARK (flush) ---

module pod_id_marker() {
    // Three grooves cut 0.6 mm into the top, so the lid stays flat at 58 (level with the
    // cell top plate) and a finger can still tell the brain pod from the cells.
    for(ry = [-6, 0, 6])
        translate([-7.5, ry - 1, lid_h - 0.6]) cube([15, 2, 1]);
}

// --- MAIN LID MODULE ---

module esp32_pod_lid() {
    difference() {
        lid_cap_body();
        power_jack_hole();
        lid_screw_holes();
        pod_id_marker();
    }
}

// --- RENDER ---
esp32_pod_lid();
