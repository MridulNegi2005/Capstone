// ELECTRONICS FRAME - carries the ULN2003 driver and the MCP23017 expander on the
// motor, so the electronics are built and soldered outside the box and lowered in
// as one unit with the motor. The box does not change.
//
// No screws, no inserts:
//   * two split snap pins go down through the motor's ear holes and click under them;
//   * each board pushes onto pegs that enter its corner holes (they set its height),
//     and side hooks click over its front face at those corners.
//
// Above the ears there is 6.5 mm of free height up to the base plate; only the 9 mm
// cam hub passes through it. Each board hangs where it was before, 0.2 mm over the
// old floor holders and 0.4 mm under the base plate.
//
// Print deck face down, hangers up, no supports: print_electronics_frame().
include <electronics_envelopes.scad>
include <motor_spec.scad>
include <hall_interface.scad>

// --- what it hangs from ---------------------------------------------------
ear_xy      = [for (s = [-1, 1]) [-motor_shaft_off, s * motor_ear_span / 2]];
ear_top_z   = 15.5 + motor_can_h;          // 34.5, ear plate top (motor_env)
ear_t       = 1.0;                         // ear plate thickness (motor_env)
ear_hole_d  = 4.2;                         // ASSUMED 28BYJ-48 ear hole; check with a 4 mm drill shank
base_under  = 41.0;                        // base plate underside
hub_clear_r = motor_boss_dia / 2 + 2.0;

roof_z  = base_under - 0.4;                // 40.6, highest anything goes
deck_z0 = ear_top_z + 0.1;
deck_z1 = roof_z;                          // full 6 mm: prints face down with no supports
deck_t  = deck_z1 - deck_z0;

// snap pin through each ear
pin_d      = ear_hole_d - 0.4;             // 3.8
barb_d     = ear_hole_d + 0.6;             // 4.8: 0.3 per side catches under the ear
barb_h     = 1.6;
pin_slot   = 1.2;
pin_root_z = deck_z0 + 3.6;                // the halves flex from here, inside a pocket
pin_pocket = pin_d + 1.6;

// --- boards ------------------------------------------------------------------
// Corner-hole centres from the board edges, measured 2026-11-23.
drv_hole_in = [2.2, 2.2];                  // MEASURED, hole 2.2
drv_hole_d  = 2.2;
mcp_hole_in = [1.65, 1.65];                // MEASURED: 0.65 edge gap + 1.0 radius, hole 2.0
mcp_hole_d  = 2.0;
peg_len     = 1.2;                         // board is 1.6
pad_t       = 2.0;                         // stands the board off its solder joints
bar_t       = 2.4;
drv_pw      = 3.6;                         // pad and bar width across the board
mcp_pw      = 3.2;

hook_t    = 1.0;                           // arm thickness, flexes sideways
hook_gap  = 0.4;                           // arm to board edge
hook_lip  = 0.5;                           // over the front face
hook_h    = 3.0;
hook_play = 0.15;                          // board front to lip

drv_z0 = roof_z - drv_h;                   // 8.6, the floor holders end at 8.4
mcp_z0 = drv_z0;
mcp_z1 = mcp_z0 + mcp_h;

drv_back_x  = drv_x - pcb / 2;             // 12.5, back face toward the motor
drv_front_x = drv_x + pcb / 2;
mcp_back_y  = mcp_y + pcb / 2;             // -22.46, back face toward the motor
mcp_front_y = mcp_y - pcb / 2;

$fn = 48;

function drv_holes() = [for (s = [-1, 1], t = [0, 1])
    [s * (drv_l / 2 - drv_hole_in[0]), t == 0 ? drv_z0 + drv_hole_in[1] : drv_z0 + drv_h - drv_hole_in[1]]];
function mcp_holes() = [for (s = [-1, 1], t = [0, 1])
    [s * (mcp_l / 2 - mcp_hole_in[0]), t == 0 ? mcp_z0 + mcp_hole_in[1] : mcp_z1 - mcp_hole_in[1]]];
function clamp_z(z0, z1, a, b) = [max(z0, a), min(z1, b)];

// --- deck ----------------------------------------------------------------------
// One rounded plate over the motor top with a window round the cam hub, plus the
// strip to the expander hangers. Every corner is rounded.
module deck2d() {
    y_lo = mcp_back_y + pad_t + 0.3;
    y_hi = drv_l / 2 - drv_hole_in[0] + drv_pw / 2 - 0.3;
    x_hi = drv_back_x - pad_t - 0.5;
    xm   = mcp_l / 2 - mcp_hole_in[0] + mcp_pw / 2 - 0.3;
    difference() {
        offset(r = 1) offset(r = -2) offset(r = 1) union() {
            translate([-11.5, y_lo]) square([x_hi + 11.5, y_hi - y_lo]);
            translate([-xm, y_lo]) square([2 * xm, 3.0]);
        }
        offset(r = 2) offset(delta = -2) translate([-3.5, -13.0]) square([10.0, 25.5]);   // window
        circle(r = hub_clear_r);
    }
}

// --- driver: board in the YZ plane, chip side +X --------------------------------
module drv_hanger(s) {
    y  = s * (drv_l / 2 - drv_hole_in[0]);
    x1 = drv_back_x - pad_t;
    edge = s * drv_l / 2;
    translate([x1 - bar_t, y - drv_pw / 2, drv_z0]) cube([bar_t, drv_pw, deck_z1 - 0.3 - drv_z0]);
    for (h = drv_holes()) if (sign(h[0]) == s) {
        zz = clamp_z(drv_z0, drv_z0 + drv_h, h[1] - 2.5, h[1] + 2.5);
        translate([x1 - 0.01, y - drv_pw / 2, zz[0]]) cube([pad_t + 0.01, drv_pw, zz[1] - zz[0]]);
        translate([drv_back_x - 0.01, h[0], h[1]]) rotate([0, 90, 0])
            cylinder(d1 = drv_hole_d - 0.3, d2 = drv_hole_d - 0.7, h = peg_len + 0.01);
        // hook: root on the back of the bar, arm beside the board edge, lip over the front
        hz = clamp_z(drv_z0, drv_z0 + drv_h, h[1] - hook_h / 2, h[1] + hook_h / 2);
        ya = edge + s * hook_gap;
        yb = ya + s * hook_t;
        xl = drv_front_x + hook_play;
        translate([x1 - bar_t, min(y + s * drv_pw / 2, yb), hz[0]])
            cube([1.0, abs(yb - (y + s * drv_pw / 2)), hz[1] - hz[0]]);
        translate([x1 - bar_t, min(ya, yb), hz[0]]) cube([xl + 1.0 - (x1 - bar_t), hook_t, hz[1] - hz[0]]);
        hull() {
            translate([xl, min(edge - s * hook_lip, ya), hz[0]]) cube([0.01, abs(ya - (edge - s * hook_lip)) + 0.01, hz[1] - hz[0]]);
            translate([xl + 1.0 - 0.01, min(ya, ya - s * 0.01), hz[0]]) cube([0.01, 0.01, hz[1] - hz[0]]);
            translate([xl, min(ya, yb), hz[0]]) cube([1.0, hook_t, hz[1] - hz[0]]);
        }
    }
}

// --- expander: board in the XZ plane, parts toward the wall (-Y) -----------------
module mcp_hanger(s) {
    x  = s * (mcp_l / 2 - mcp_hole_in[0]);
    y1 = mcp_back_y + pad_t;
    edge = s * mcp_l / 2;
    translate([x - mcp_pw / 2, y1, mcp_z0]) cube([mcp_pw, bar_t, deck_z1 - 0.3 - mcp_z0]);
    for (h = mcp_holes()) if (sign(h[0]) == s) {
        zz = clamp_z(mcp_z0, mcp_z1, h[1] - 2.5, h[1] + 2.5);
        translate([x - mcp_pw / 2, mcp_back_y, zz[0]]) cube([mcp_pw, pad_t + 0.01, zz[1] - zz[0]]);
        translate([h[0], mcp_back_y + 0.01, h[1]]) rotate([90, 0, 0])
            cylinder(d1 = mcp_hole_d - 0.3, d2 = mcp_hole_d - 0.7, h = peg_len + 0.01);
        hz = clamp_z(mcp_z0, mcp_z1, h[1] - hook_h / 2, h[1] + hook_h / 2);
        xa = edge + s * hook_gap;
        xb = xa + s * hook_t;
        yl = mcp_front_y - hook_play;
        ytop = y1 + bar_t;
        translate([min(x + s * mcp_pw / 2, xb), ytop - 1.0, hz[0]])
            cube([abs(xb - (x + s * mcp_pw / 2)), 1.0, hz[1] - hz[0]]);
        translate([min(xa, xb), yl - 1.0, hz[0]]) cube([hook_t, ytop - (yl - 1.0), hz[1] - hz[0]]);
        hull() {
            translate([min(edge - s * hook_lip, xa), yl - 0.01, hz[0]]) cube([abs(xa - (edge - s * hook_lip)) + 0.01, 0.01, hz[1] - hz[0]]);
            translate([min(xa, xa - s * 0.01), yl - 1.0, hz[0]]) cube([0.01, 0.01, hz[1] - hz[0]]);
            translate([min(xa, xb), yl - 1.0, hz[0]]) cube([hook_t, 1.0, hz[1] - hz[0]]);
        }
    }
}

// --- ear snap pin ------------------------------------------------------------------
module ear_pin() {
    difference() {
        union() {
            translate([0, 0, ear_top_z - ear_t - 0.1]) cylinder(d = pin_d, h = pin_root_z - (ear_top_z - ear_t - 0.1) + 0.01);
            translate([0, 0, ear_top_z - ear_t - 0.1 - barb_h]) cylinder(d1 = pin_d - 0.6, d2 = barb_d, h = barb_h);
        }
        translate([-pin_slot / 2, -barb_d, ear_top_z - ear_t - 0.1 - barb_h - 1]) cube([pin_slot, 2 * barb_d, pin_root_z - 1.0 - (ear_top_z - ear_t - 0.1 - barb_h - 1)]);
    }
}

// The Hall retainer hangs under the base plate; nothing may enter its space.
module hall_retainer_shape() {
    translate([-4, homing_mag_r - 2.6, 0]) cube([8, 3.6, 0.8]);
    for (sx = [-1, 1]) hull() {
        translate([sx * 3, homing_mag_r, 0]) cylinder(d = 2, h = 0.8);
        translate([sx * 6, 25.5, 0]) cylinder(d = 4.5, h = 0.8);
    }
}
module hall_retainer_keepout() translate([0, 0, 39.2]) linear_extrude(3) offset(r = 0.5) projection() hall_retainer_shape();

module electronics_frame() {
    difference() {
        union() {
            translate([0, 0, deck_z0]) linear_extrude(deck_t) deck2d();
            for (s = [-1, 1]) { drv_hanger(s); mcp_hanger(s); }
        }
        for (p = ear_xy) translate([p[0], p[1], deck_z0 - 1]) cylinder(d = pin_pocket, h = pin_root_z - deck_z0 + 1);
        translate([0, 0, deck_z0 - 1]) cylinder(r = hub_clear_r, h = 20);
        hall_retainer_keepout();
        // the motor's ear plate (7 mm wide, 1 mm thick, under the deck) passes the expander hanger
        hull() for (p = ear_xy) translate([p[0], p[1], ear_top_z - 1.3]) cylinder(d = 7.8, h = deck_z0 - ear_top_z + 1.3 - 0.05);
    }
    for (p = ear_xy) translate([p[0], p[1], 0]) ear_pin();
}

module print_electronics_frame() translate([0, 0, roof_z]) rotate([180, 0, 0]) electronics_frame();

// boards where the frame puts them
module driver_on_frame() translate([0, 0, drv_z0 - seat_z]) driver_env();
module mcp_on_frame()    translate([0, 0, mcp_z0 - seat_z]) mcp_env();

assert(drv_z0 > 8.4 + 0.15, "driver would sit on the old floor holder");
assert(norm(ear_xy[0]) - pin_pocket / 2 > hub_clear_r, "ear pin pocket runs into the hub clearance");
assert(mcp_l / 2 - mcp_hole_in[0] + mcp_pw / 2 < mcp_l / 2 + hook_gap - 0.4, "expander bar too close to its hook arm");

if (is_undef(no_print)) print_electronics_frame();
