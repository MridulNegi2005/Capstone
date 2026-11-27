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
body_back  = bar_y0 + sw_body_d + 0.1;
leg_slot   = [sw_leg_x - 0.8, sw_leg_x + 0.8];   // legs at +-3.25 (0.7 thick) plus solder
keep_fit   = 0.15;                 // keeper stick to slot, per side
keep_proud = 0.2;                  // stick top above the bar top; the lid is 0.3 above the bar

bar_h = bar_top_z - pod_floor;
win_z0 = nav_z + 7;                // window bottom = top of the switch slots
win_z1 = bar_top_z - 3;            // window top; the 3 mm strip above it has a hole per keeper stick
sw_top = nav_z + 3;                // top of a 6 x 6 switch body

// assembled position: x/y as in the pod, z from the pod floor
module switch_bar() {
    difference() {
        union() {
            translate([-bar_half, bar_y0, pod_floor]) cube([2 * bar_half, bar_y1 - bar_y0, bar_h]);
            translate([-mid_half, bar_y0 - lip_t, pod_floor]) cube([2 * mid_half, lip_t + 0.01, bar_h]);
        }
        for (nx = nav_x_positions) {
            z0 = nav_z - sw_body / 2;
            // body slot up to the window, closed at the back; above the window a hole for the keeper stick
            translate([nx - sw_body / 2, bar_y0 - 0.01, z0]) cube([sw_body, body_back - bar_y0 + 0.01, win_z0 - z0 + 0.01]);
            translate([nx - sw_body / 2, bar_y0 - 0.01, win_z1 - 0.01]) cube([sw_body, body_back - bar_y0 + 0.01, bar_top_z - win_z1 + 1]);
            // plunger slot through the front lip, open to the top
            translate([nx, bar_y0 + 0.01, nav_z]) rotate([90, 0, 0]) cylinder(d = lip_hole, h = lip_t + 1, $fn = 40);
            translate([nx - lip_hole / 2, bar_y0 - lip_t - 1, nav_z]) cube([lip_hole, lip_t + 1.02, win_z0 - nav_z + 0.01]);
            // two leg slots through the back wall, open to the top; the wall between them takes the press
            for (sx = [-1, 1]) translate([nx + (sx > 0 ? leg_slot[0] : -leg_slot[1]), body_back - 0.2, z0])
                cube([leg_slot[1] - leg_slot[0], bar_y1 - body_back + 1.2, win_z0 - z0 + 0.01]);
        }
        // window above the switches: a finger grip, less plastic, and the way in for the switches
        translate([-bar_half + 4, bar_y0 - lip_t - 1, win_z0]) cube([2 * bar_half - 8, bar_y1 - bar_y0 + lip_t + 2, win_z1 - win_z0]);
    }
}

// keeper stick: sits on the switch, the lid sits on it
keep_h = bar_top_z + keep_proud - sw_top - 0.15;
module keeper(nx) translate([nx - sw_body / 2 + keep_fit, bar_y0 + keep_fit, sw_top + 0.15])
    cube([sw_body - 2 * keep_fit, body_back - bar_y0 - 2 * keep_fit, keep_h]);

// a 6x6x5 tactile switch seated in the bar, for checks
module switch_seated(nx) {
    translate([nx - 3, bar_y0, nav_z - 3]) cube([6, sw_body_d, 6]);
    translate([nx, bar_y0 + 0.01, nav_z]) rotate([90, 0, 0]) cylinder(d = 3.5, h = sw_plunger + 0.01, $fn = 30);
    for (sx = [-1, 1], sz = [-1, 1]) translate([nx + sx * sw_leg_x - 0.35, bar_y0 + sw_body_d, nav_z + sz * 2.25 - 0.35]) cube([0.7, 4, 0.7]);
}

module switch_bar_print() {
    translate([0, 0, -(bar_y0 - lip_t)]) rotate([90, 0, 0]) switch_bar();
    // the three keeper sticks lie flat beside the bar
    for (i = [0:2]) translate([-12 + i * 9, -bar_top_z - 4 - keep_h, 0])
        cube([sw_body - 2 * keep_fit, keep_h, body_back - bar_y0 - 2 * keep_fit]);
}

assert(nav_plunger_gap + sw_plunger - lip_t > 0.6, "bar front too close to the button flanges");
assert(mid_half < rail_in_x, "lip part would hit the rails");
assert(leg_slot[0] > lip_hole / 2 + 0.2, "back wall between the leg slots is too narrow");
assert(keep_proud < 0.3, "keeper stick would stop the lid closing");

if (is_undef(no_print)) switch_bar_print();
