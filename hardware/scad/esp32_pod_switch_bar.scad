// =========================================================
// COMPONENT: ESP32 BRAIN POD — Switch Bar (v3, switches drop in from the top)
// PRINTABLE PART 3 of 3. PETG, print lying on its front face, no supports.
//
// v1 carried the switches as it slid down the rails, so each plunger had to pass its
// button flange with 0.15 mm to spare. It jammed.
// v2 went in empty and the switches pushed in from behind under two printed hooks. A
// press pushes the switch BACKWARDS, straight into those hooks, and they let go.
// v3: a solid wall behind every switch takes the press. The switches drop in from above.
// 1. Push each button through its front-wall hole from inside the pod, flat side down.
// 2. Slide the empty bar down the two shell rails until it rests on the floor.
// 3. Solder the wires on the switch legs outside the pod.
// 4. Pass each switch in through the big window from behind and lower it into its slot,
//    plunger to the front. The plunger runs down the slot in the front lip; the four legs
//    run down the two slots in the back wall.
// 5. Drop a keeper stick down through the hole in the top strip onto each switch. The lid
//    holds the sticks down, and the sticks hold the switches down.
// To remove a switch: lid off, pull the stick, lift the switch out through the window.
// =========================================================

include <esp32_pod_params.scad>

lip_t      = 0.8;                  // front skin the switch body rests against
lip_hole   = 4.4;                  // plunger 3.5
mid_half   = rail_in_x - 0.3;      // the lip part stays inside the rails
sw_depth   = 4.0;                  // MEASURED 2026-11-30: 3.0 body + corner dots and corner lugs = 4.0 (sw_body_d 3.5 was wrong)
body_back  = bar_y0 + sw_depth + 0.7;   // 4.7 deep slot (2026-12-04: 4.4 -> 4.7 for margin). bar_y1 stays put, so the shell rails do not change
// 2026-11-30: soldered legs with heat-shrink did not fit, and the 6.3 body slot was tight.
body_w     = 7.6;                  // 6.0 switch, wider at the corner lugs (2026-12-04: 7.0 -> 7.6 for margin)
leg_slot   = [1.9, sw_leg_x + 2.45];   // 2026-12-04: outer edge 5.3 -> 5.7, 3.8 wide
//   // 1.9 .. 5.3: 3.4 wide round the leg at 3.25, for solder + heat-shrink (was 1.6, then 2.55)
keep_fit   = 0.40;                 // keeper stick to slot, per side. 0.15 jammed: the strip hole prints sideways and sags
keep_cham  = 0.8;                  // lead-in on the stick's bottom end and on the strip hole
back_rib   = 2.4;                  // extra wall behind each switch, between its leg slots (1.6 + 1.6 = 3.2)
keep_proud = 0.2;                  // stick top above the bar top; the lid is 0.3 above the bar

bar_h = bar_top_z - pod_floor;
win_z0 = nav_z + 7;                // window bottom = top of the switch slots
win_z1 = bar_top_z - 3;            // window top; the 3 mm strip above it has a hole per keeper stick
sw_top = nav_z + 3;                // top of a 6 x 6 switch body
win_w  = body_w + 2.0;              // per-switch window

// assembled position: x/y as in the pod, z from the pod floor
module switch_bar() {
    difference() {
        union() {
            translate([-bar_half, bar_y0, pod_floor]) cube([2 * bar_half, bar_y1 - bar_y0, bar_h]);
            translate([-mid_half, bar_y0 - lip_t, pod_floor]) cube([2 * mid_half, lip_t + 0.01, bar_h]);
            // rib behind each switch: the part of the back wall that takes the press, doubled.
            // It stays inside the leg slots and inside the rails, so the shell does not change.
            for (nx = nav_x_positions) translate([nx - leg_slot[0] + 0.1, bar_y1 - 0.01, pod_floor])
                cube([2 * (leg_slot[0] - 0.1), back_rib + 0.01, win_z0 - pod_floor]);
        }
        for (nx = nav_x_positions) {
            z0 = nav_z - body_w / 2;
            // body slot up to the window, closed at the back; above the window a hole for the keeper stick
            translate([nx - body_w / 2, bar_y0 - 0.01, z0]) cube([body_w, body_back - bar_y0 + 0.01, win_z0 - z0 + 0.01]);
            translate([nx - body_w / 2, bar_y0 - 0.01, win_z1 - 0.01]) cube([body_w, body_back - bar_y0 + 0.01, bar_top_z - win_z1 + 1]);
            // lead-in at the top of the keeper hole
            translate([nx, (bar_y0 + body_back) / 2, bar_top_z - keep_cham]) linear_extrude(keep_cham + 0.01, scale = [(body_w + 2 * keep_cham) / body_w, (body_back - bar_y0 + 2 * keep_cham) / (body_back - bar_y0)])
                square([body_w, body_back - bar_y0], center = true);
            // plunger slot through the front lip, open to the top
            translate([nx, bar_y0 + 0.01, nav_z]) rotate([90, 0, 0]) cylinder(d = lip_hole, h = lip_t + 1, $fn = 40);
            translate([nx - lip_hole / 2, bar_y0 - lip_t - 1, nav_z]) cube([lip_hole, lip_t + 1.02, win_z0 - nav_z + 0.01]);
            // two leg slots through the back wall, open to the top; the wall between them takes the press
            for (sx = [-1, 1]) translate([nx + (sx > 0 ? leg_slot[0] : -leg_slot[1]), bar_y0 + sw_depth - 0.1, z0])   // from the switch's back face
                cube([leg_slot[1] - leg_slot[0], bar_y1 - (bar_y0 + sw_depth) + back_rib + 1.2, win_z0 - z0 + 0.01]);
        }
        // one window above each switch: the way in for the switch. Pillars between the windows
        // hold the top strip, so it prints upright with 8.6 mm bridges (one 34 mm window sagged).
        for (nx = nav_x_positions) translate([nx - win_w / 2, bar_y0 - lip_t - 1, win_z0]) cube([win_w, bar_y1 - bar_y0 + lip_t + back_rib + 2, win_z1 - win_z0]);
    }
}

// keeper stick: sits on the switch, the lid sits on it
keep_h = bar_top_z + keep_proud - sw_top - 0.15;
keep_sz = [6.2, 3.6];   // fixed 2026-12-04 at the printed sticks' size, so they still fit the wider slot
// the stick, bottom end chamfered so it finds the hole and slides past the window edge
module keeper_shape() hull() {
    translate([keep_cham, keep_cham, 0]) cube([keep_sz[0] - 2 * keep_cham, keep_sz[1] - 2 * keep_cham, 0.01]);
    translate([0, 0, keep_cham]) cube([keep_sz[0], keep_sz[1], keep_h - keep_cham]);
}
module keeper(nx) translate([nx - keep_sz[0] / 2, bar_y0 + keep_fit, sw_top + 0.15]) keeper_shape();

// a 6x6x5 tactile switch seated in the bar, for checks
module switch_seated(nx) {
    translate([nx - 3.1, bar_y0, nav_z - 3.1]) cube([6.2, sw_depth, 6.2]);   // 6.2 at the corner lugs, 4.0 deep
    translate([nx, bar_y0 + 0.01, nav_z]) rotate([90, 0, 0]) cylinder(d = 3.5, h = sw_plunger + 0.01, $fn = 30);
    for (sx = [-1, 1], sz = [-1, 1]) translate([nx + sx * sw_leg_x - 1.2, bar_y0 + sw_depth, nav_z + sz * 2.25 - 1.2]) cube([2.4, 4, 2.4]);   // leg with solder and 2.4 heat-shrink
}

// 2026-11-30: prints UPRIGHT, as it stands in the pod. Lying on its front face, the back wall
// bridged each switch slot and the sagging strands blocked the slots.
sticks = true;   // -D sticks=false: the bar alone, when the sticks from an earlier print are reused
module switch_bar_print() {
    translate([0, 0, -pod_floor]) switch_bar();
    // the three keeper sticks lie on their side in front of the bar, chamfered end toward -Y
    if (sticks) for (i = [0:2]) translate([-12 + i * 9, bar_y0 - 12, 0]) rotate([90, 0, 0]) keeper_shape();
}

assert(nav_plunger_gap + sw_plunger - lip_t > 0.6, "bar front too close to the button flanges");
assert(mid_half < rail_in_x, "lip part would hit the rails");
assert(2 * leg_slot[0] >= 3.6, "wall between the leg slots, which takes the press, is under 3.6 wide");
assert(bar_y1 - body_back + back_rib >= 2.4, "wall behind the switch is too thin to take a press");
assert(nav_x_positions[1] - nav_x_positions[0] - win_w > 3, "pillar between two windows is too thin");
assert(keep_proud < 0.3, "keeper stick would stop the lid closing");

if (is_undef(no_print)) switch_bar_print();
