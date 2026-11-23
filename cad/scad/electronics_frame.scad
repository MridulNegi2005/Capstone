// ELECTRONICS FRAME - carries the ULN2003 driver and the MCP23017 expander on the
// motor, so the electronics are built and soldered outside the box and lowered in
// as one unit with the motor. The box does not change.
//
// It screws to the top of the two motor ears. Above the ears there is 6.5 mm of
// free height up to the base plate; only the 9 mm cam hub passes through it.
//
// Fasteners (all owned):
//   2x M2.5x8 pan screw up through the motor ears, TWO washers under each head,
//      into 2x M2.5x5 brass inserts melted into the deck from below.
//      With one washer the screw tip touches the base plate.
//   8x M2x5 pan screw through the board corner holes into the pads (self-tapping
//      into the 1.6 mm pilots). The driver goes on from its chip side, the
//      expander from its part side.
//
// Each board hangs in the same place as before, 0.2 mm over the old floor holders
// and 0.4 mm under the base plate.
//
// Print deck face down, hangers up, no supports: print_electronics_frame().
include <electronics_envelopes.scad>
include <motor_spec.scad>
include <hall_interface.scad>

// --- what it hangs from ---------------------------------------------------
ear_xy      = [for (s = [-1, 1]) [-motor_shaft_off, s * motor_ear_span / 2]];
ear_top_z   = 15.5 + motor_can_h;          // 34.5, ear plate top (motor_env)
base_under  = 41.0;                        // base plate underside
hub_clear_r = motor_boss_dia / 2 + 2.0;

roof_z  = base_under - 0.4;                // 40.6, highest anything goes
deck_z0 = ear_top_z + 0.1;
deck_z1 = roof_z;                          // full 6 mm: prints face down with no supports
deck_t  = deck_z1 - deck_z0;

insert_d     = 3.5;                        // same bore the box posts take
insert_depth = 5.5;
screw_clear  = 2.8;
boss_d       = 7.4;

// --- boards ------------------------------------------------------------------
// Corner-hole centres from the board edges, measured 2026-11-23.
drv_hole_in = [2.2, 2.2];                  // MEASURED: hole centre from the side edge, from the top/bottom edge (hole 2.2)
mcp_hole_in = [1.65, 1.65];                // MEASURED: 0.65 edge gap + 1.0 radius (hole 2.0)
pilot_d     = 1.6;                         // M2 self-tapping
pad         = 5.0;                         // square pad around each hole
pad_t       = 2.0;                         // stands the board off its solder joints
bar_t       = 2.4;

drv_z0 = roof_z - drv_h;                   // 8.6, the floor holders end at 8.4
mcp_z0 = drv_z0;
mcp_z1 = mcp_z0 + mcp_h;

drv_back_x = drv_x - pcb / 2;                // board back face, toward the motor
mcp_back_y = mcp_y + pcb / 2;                // board back face, toward the motor

$fn = 48;

function drv_holes() = [for (s = [-1, 1], t = [0, 1])
    [s * (drv_l / 2 - drv_hole_in[0]), t == 0 ? drv_z0 + drv_hole_in[1] : drv_z0 + drv_h - drv_hole_in[1]]];
function mcp_holes() = [for (s = [-1, 1], t = [0, 1])
    [s * (mcp_l / 2 - mcp_hole_in[0]), t == 0 ? mcp_z0 + mcp_hole_in[1] : mcp_z1 - mcp_hole_in[1]]];

// --- deck ----------------------------------------------------------------------
module deck2d() {
    difference() {
        union() {
            translate([-11.5, -21.5]) square([8.0, 43.0]);                             // over both ears
            for (s = [-1, 1]) {
                y = s * (drv_l / 2 - drv_hole_in[0]);
                translate([-7.5, y - 2.3]) square([drv_back_x - pad_t - 0.5 + 7.5, 4.6]);   // to the driver hangers, ends inside the bar
            }
            translate([-(mcp_l / 2 - mcp_hole_in[0]) - pad / 2 + 0.3, mcp_back_y + pad_t + 0.3])
                square([mcp_l - 2 * mcp_hole_in[0] + pad - 0.6, 3.0]);                       // to the expander hangers
        }
        circle(r = hub_clear_r);
    }
}

// --- hangers -------------------------------------------------------------------
// Driver: one vertical bar per end, behind the board, pads at its two holes.
module drv_hanger(s) {
    y = s * (drv_l / 2 - drv_hole_in[0]);
    x1 = drv_back_x - pad_t;
    difference() {
        union() {
            translate([x1 - bar_t, y - pad / 2, drv_z0]) cube([bar_t, pad, deck_z1 - 0.3 - drv_z0]);
            for (h = drv_holes()) if (sign(h[0]) == s)
                translate([x1 - 0.01, y - pad / 2, max(h[1] - pad / 2, drv_z0)]) cube([pad_t + 0.01, pad, min(h[1] + pad / 2, drv_z0 + drv_h) - max(h[1] - pad / 2, drv_z0)]);
        }
        for (h = drv_holes()) if (sign(h[0]) == s)
            translate([x1 - bar_t - 1, h[0], h[1]]) rotate([0, 90, 0]) cylinder(d = pilot_d, h = bar_t + pad_t + 2);
    }
}

// Expander: the parts face the wall, so the hanger is on its motor side.
module mcp_hanger(s) {
    x = s * (mcp_l / 2 - mcp_hole_in[0]);
    y1 = mcp_back_y + pad_t;
    difference() {
        union() {
            translate([x - pad / 2, y1, mcp_z0]) cube([pad, bar_t, deck_z1 - 0.3 - mcp_z0]);
            for (h = mcp_holes()) if (sign(h[0]) == s)
                translate([x - pad / 2, mcp_back_y, max(h[1] - pad / 2, mcp_z0)]) cube([pad, pad_t + 0.01, min(h[1] + pad / 2, mcp_z1) - max(h[1] - pad / 2, mcp_z0)]);
        }
        for (h = mcp_holes()) if (sign(h[0]) == s)
            translate([h[0], mcp_back_y - 1, h[1]]) rotate([-90, 0, 0]) cylinder(d = pilot_d, h = bar_t + pad_t + 2);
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
        for (p = ear_xy) translate([p[0], p[1], 0]) {
            translate([0, 0, deck_z0 - 1]) cylinder(d = insert_d, h = insert_depth + 1);
            translate([0, 0, deck_z0]) cylinder(d = screw_clear, h = 20);
        }
        translate([0, 0, deck_z0 - 1]) cylinder(r = hub_clear_r, h = 20);
        hall_retainer_keepout();
        // the motor's ear plate (7 mm wide, 1 mm thick, under the deck) passes the expander hanger
        hull() for (p = ear_xy) translate([p[0], p[1], ear_top_z - 1.3]) cylinder(d = 7.8, h = deck_z0 - ear_top_z + 1.3 - 0.05);   // stops short of the deck face: coplanar cuts leave slivers
    }
}

module print_electronics_frame() translate([0, 0, roof_z]) rotate([180, 0, 0]) electronics_frame();

// boards where the frame puts them
module driver_on_frame() translate([0, 0, drv_z0 - seat_z]) driver_env();
module mcp_on_frame()    translate([0, 0, mcp_z0 - seat_z]) mcp_env();

assert(deck_t >= 5.5, "deck too thin for the 5 mm inserts");
assert(drv_z0 > 8.4 + 0.15, "driver would sit on the old floor holder");
assert(norm(ear_xy[0]) - boss_d / 2 > hub_clear_r, "ear boss runs into the hub clearance");

if (is_undef(no_print)) print_electronics_frame();
