// Printed return-spring sheet. See the finger_* block in mech_layout.scad.
// Built in the assembled frame: the sheet top touches the top-plate underside.
// print_finger_sheet() lays it flat for the printer, ridges up. It must be a
// ROTATION: the six tongues are not symmetric, so a mirror prints the mirror-image
// sheet, which only fits the top plate upside down.
include <mech_layout.scad>

ridge_len = 4.0;     // across the beam (was 2.6), clipped to the paddle; the beam is link_thickness wide
ridge_w   = 1.2;     // along the beam
ridge_r   = 0.6;     // rounded contact edge
// 2026-11-30: the ridges slid off the beams. The beam is 1.0 wide and ends 0.4 past the ridge
// centre, and the sheet could shift 0.35 on its screws. Three changes:
ridge_along = 1.6;   // ridge length along the beam (was ridge_w 1.2): still on the beam after a 0.5 shift outward
saddle_w    = link_thickness + 0.3;   // groove in the ridge underside that straddles the beam and centres it
saddle_d    = 0.2;
sheet_hole  = 2.8;   // M2.5 screw (was 3.2): the sheet cannot drift on its screws
// 2026-11-30: the heads still slipped off sideways, and three tongues cracked at the root.
// The tongue tip widens into a paddle that carries a wider head. It stays 1.0 inside the
// top-plate pockets, which are NOT changed (finger_relief2d keeps the old tongue outline).
paddle_w     = 4.0;  // full width at the head (tongue finger_w)
paddle_fwd   = 1.2;  // full width this far toward the root from the ridge centre
paddle_taper = 2.0;  // then narrows to finger_w over this length
root_r       = finger_slot;   // fillet where each tongue meets the frame: the slot end becomes a quarter circle
mark_d    = 1.6;     // orientation dot, engraved in the top face at the -X,+Y corner (same corner as the comb dot)
mark_h    = 0.4;
mark_xy   = [-base_length / 2 + 3.5, base_width / 2 - 3.5];

function tg_a(d) = (dot_pos(d) - foot_pos(d)) / norm(dot_pos(d) - foot_pos(d));

module strip2d(d, back, fwd, w) {
    t = finger_tip(d); u = finger_axis(d); n = [-u[1], u[0]] * w / 2;
    p0 = t - u * back; p1 = t + u * fwd;
    polygon([p0 + n, p1 + n, p1 - n, p0 - n]);
}
module paddle2d(d) hull() {
    strip2d(d, ridge_w, paddle_fwd, paddle_w);
    strip2d(d, ridge_w, paddle_fwd + paddle_taper, finger_w);
}
module root_fillet2d(d) translate(finger_tip(d)) rotate(finger_dirs[d - 1]) for (k = [-1, 1]) scale([1, k])
    difference() {
        translate([finger_len - root_r, finger_w / 2 - 0.01]) square([root_r + 0.01, root_r + 0.01]);
        translate([finger_len - root_r, finger_w / 2 + root_r]) circle(r = root_r, $fn = 48);
    }
module tongue2d(d) {   // root runs 0.5 into the frame
    strip2d(d, ridge_w, finger_len + 0.5, finger_w);
    paddle2d(d);
    root_fillet2d(d);
}
module slot2d(d) {
    strip2d(d, ridge_w + finger_slot, finger_len, finger_w + 2 * finger_slot);
    offset(delta = finger_slot) paddle2d(d);
}
// The part of each tongue that lifts with its arm (for the clash checks).
module tongue_zone2d() for (d = [1:6]) { strip2d(d, ridge_w, finger_len, finger_w); paddle2d(d); }

module frame2d() {
    difference() {
        offset(r = 2) offset(delta = -2) square([base_length, base_width], center = true);
        circle(r = 5.0, $fn = 64);                                    // the dot cluster
        for (sx = [-1, 1], sy = [-1, 1])
            translate([sx * standoff_x, sy * standoff_y]) circle(d = sheet_hole, $fn = 32);
        for (d = [1:6]) slot2d(d);
    }
}

module ridge(d) {
    t = finger_tip(d); a = tg_a(d);
    z_top = plate_under_z - finger_t;
    z_bot = beam_top_z - finger_preload;
    intersection() {
    translate([0, 0, z_bot - 1]) linear_extrude(z_top - z_bot + 2) offset(delta = -0.05) paddle2d(d);   // 0.05 in: no faces on the paddle edge
    translate([t[0], t[1], 0])
        rotate([0, 0, atan2(a[1], a[0])])          // local x = along the beam
            difference() {
                hull() {
                    translate([-ridge_along / 2, -ridge_len / 2, z_top - 0.01])
                        cube([ridge_along, ridge_len, 0.02]);
                    for (sx = [-1, 1]) translate([sx * (ridge_along / 2 - ridge_r), 0, z_bot + ridge_r])
                        rotate([90, 0, 0]) cylinder(r = ridge_r, h = ridge_len, center = true, $fn = 24);
                }
                translate([-ridge_along, -saddle_w / 2, z_bot - 1]) cube([2 * ridge_along, saddle_w, 1 + saddle_d]);
            }
    }
}

module finger_sheet() {
    difference() {
        translate([0, 0, plate_under_z - finger_frame_t])
            linear_extrude(finger_frame_t) frame2d();
        translate([mark_xy[0], mark_xy[1], plate_under_z - mark_h])
            cylinder(d = mark_d, h = mark_h + 1, $fn = 32);
    }
    translate([0, 0, plate_under_z - finger_t])
        linear_extrude(finger_t) for (d = [1:6]) tongue2d(d);
    for (d = [1:6]) ridge(d);
}

// Footprint used by the top plate to cut the relief pockets.
module finger_relief2d(grow = finger_relief_grow) offset(r = grow) for (d = [1:6]) strip2d(d, ridge_w, finger_len, finger_w);

module print_finger_sheet() {
    translate([0, 0, plate_under_z]) rotate([180, 0, 0]) finger_sheet();
}

assert(norm(mark_xy - [-standoff_x, standoff_y]) > 1.6 + mark_d / 2 + 0.8,
       "orientation dot runs into the corner screw hole");
assert(beam_top_z - finger_preload + ridge_r * 2 < plate_under_z - finger_t,
       "ridge is shorter than its own rounded tip");

if (is_undef(no_print)) print_finger_sheet();
