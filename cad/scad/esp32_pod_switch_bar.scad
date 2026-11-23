// =========================================================
// COMPONENT: ESP32 BRAIN POD — Switch Bar (v2, switches go in from behind)
// PRINTABLE PART 3 of 3. PETG, print lying on its front face, no supports.
//
// v1 carried the switches as it slid down the rails, so each plunger had to pass its
// button flange with 0.15 mm to spare. It jammed. Now the bar goes in empty:
// 1. Push each button through its front-wall hole from inside the pod, flat side down.
// 2. Slide the empty bar down the two shell rails until it rests on the floor.
//    Its front face clears the button flanges by 0.85 mm.
// 3. Solder the wires on the switch legs outside the pod.
// 4. Push each switch into its pocket from behind, plunger first, until the two hooks
//    click over its back. The body stops on the front lip; the plunger goes through
//    the lip hole and rests 0.15 mm behind the button flange.
// To remove a switch, lift the two hooks with a small screwdriver and pull it back.
// The lid stops the bar from lifting out of the rails (same as v1).
// =========================================================

include <esp32_pod_params.scad>

lip_t      = 0.8;                  // front skin the switch body stops on
lip_hole   = 4.4;                  // plunger 3.5
mid_half   = rail_in_x - 0.3;      // the lip part stays inside the rails
arm_w      = 2.4;                  // hook arm half width
arm_t      = 0.9;
arm_gap    = 0.6;                  // room for the arm to bend out
slit_w     = 0.5;
catch_h    = 0.35;                 // hook lip over the switch back
body_back  = bar_y0 + sw_body_d + 0.1;
leg_half_x = sw_leg_x + 0.65;      // legs at +-3.25 trail behind the body

bar_h = bar_top_z - pod_floor;

module hook_cuts(nx, sz) {
    zi = nav_z + sz * sw_body / 2;                 // pocket wall
    zo = zi + sz * arm_t;                          // arm outer face
    y_root = bar_y0 + 0.3;
    // gap beyond the arm, and the two side slits
    translate([nx - arm_w - slit_w, y_root, min(zo, zo + sz * arm_gap)]) cube([2 * (arm_w + slit_w), bar_y1 - y_root + 1, arm_gap]);
    for (sx = [-1, 1]) translate([nx + (sx > 0 ? arm_w : -arm_w - slit_w), y_root, min(zi, zo + sz * arm_gap) - 0.01])
        cube([slit_w, bar_y1 - y_root + 1, arm_t + arm_gap + 0.02]);
}

module hook_catch(nx, sz) {
    zi = nav_z + sz * sw_body / 2;
    hull() {
        translate([nx - arm_w, body_back, min(zi + sz * 0.1, zi - sz * catch_h)]) cube([2 * arm_w, 0.01, catch_h + 0.1]);
        translate([nx - arm_w, bar_y1 - 0.01, min(zi + sz * 0.1, zi - sz * 0.01)]) cube([2 * arm_w, 0.01, 0.11]);
    }
}

// assembled position: x/y as in the pod, z from the pod floor
module switch_bar() {
    difference() {
        union() {
            translate([-bar_half, bar_y0, pod_floor]) cube([2 * bar_half, bar_y1 - bar_y0, bar_h]);
            translate([-mid_half, bar_y0 - lip_t, pod_floor]) cube([2 * mid_half, lip_t + 0.01, bar_h]);
        }
        for (nx = nav_x_positions) {
            translate([nx - sw_body / 2, bar_y0, nav_z - sw_body / 2]) cube([sw_body, bar_y1 - bar_y0 + 1, sw_body]);
            translate([nx - leg_half_x, body_back - 0.2, nav_z - sw_body / 2]) cube([2 * leg_half_x, bar_y1 - body_back + 1.2, sw_body]);
            translate([nx, bar_y0 + 0.01, nav_z]) rotate([90, 0, 0]) cylinder(d = lip_hole, h = lip_t + 1, $fn = 40);
            for (sz = [-1, 1]) hook_cuts(nx, sz);
        }
        // window above the switches: less plastic, and a way through for the switch wires
        translate([-bar_half + 4, bar_y0 - lip_t - 1, nav_z + 7]) cube([2 * bar_half - 8, bar_y1 - bar_y0 + lip_t + 2, bar_top_z - 3 - nav_z - 7]);
    }
    for (nx = nav_x_positions, sz = [-1, 1]) hook_catch(nx, sz);
}

// a 6x6x5 tactile switch seated in the bar, for checks
module switch_seated(nx) {
    translate([nx - 3, bar_y0, nav_z - 3]) cube([6, sw_body_d, 6]);
    translate([nx, bar_y0 + 0.01, nav_z]) rotate([90, 0, 0]) cylinder(d = 3.5, h = sw_plunger + 0.01, $fn = 30);
    for (sx = [-1, 1], sz = [-1, 1]) translate([nx + sx * sw_leg_x - 0.35, bar_y0 + sw_body_d, nav_z + sz * 2.25 - 0.35]) cube([0.7, 4, 0.7]);
}

module switch_bar_print() translate([0, 0, -(bar_y0 - lip_t)]) rotate([90, 0, 0]) switch_bar();

assert(nav_plunger_gap + sw_plunger - lip_t > 0.6, "bar front too close to the button flanges");
assert(mid_half < rail_in_x, "lip part would hit the rails");

if (is_undef(no_print)) switch_bar_print();
