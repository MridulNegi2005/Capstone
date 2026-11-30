// R3 PETG COMB (2026-11-18). Arms stand on their own during assembly:
//  - a flat floor runs under every arm, 0.35 mm below its ID bumps at its lowest,
//    so a released arm rests level instead of tipping into the middle;
//  - walls on both sides of every arm, cut from the real arm shapes, so an arm
//    cannot slide or tilt sideways;
//  - the feet still drop through full-depth pockets to the cam.
// Rests on the base plate. Four M2x5 pan-head screws in counterbores hold it down.
// Orient the raised dot toward -X,+Y. Print flat side down, 0.2 mm layers.
include <mech_layout.scad>

assert(!is_undef(foot_len) && !is_undef(arm_y) && !is_undef(foot_w)
       && !is_undef(link_thickness) && !is_undef(pin_lift),
       "linkage_comb needs foot_len, arm_y, foot_w, link_thickness, pin_lift from mech_layout.scad");

// --- what the pockets hold -----------------------------------------------
// Foot and lower riser share one width across the track, so one pocket fits
// both with no step to rock in. Sized from the FOOT: if the foot is ever
// narrowed independently of the arm, these must follow the foot.
slot_fit  = 0.30;                       // 0.15/side sliding fit in resin
pocket_w  = link_thickness + slot_fit;  // TANGENTIAL - follows the arm width
pocket_l  = foot_w + slot_fit;          // RADIAL - follows the track

// The pocket has to swallow the lower riser as well as the foot, and the riser
// is riser_w radially. If riser_w ever exceeds the foot, this stops fitting.
assert(pocket_l >= riser_w + 0.2,
       str("comb pocket is ", pocket_l, "mm radially but the riser is ", riser_w));

// --- vertical (comb-local z = height above the cam flat) ----------------
rest_z     = 1.0;                       // base_plate top, relative to cam flat
clear_z    = pin_lift + 0.35;           // underside of the part over the cam
floor_z    = arm_y - 0.5;               // 3.0: ID bumps (3.15) clear it by 0.15, so a sagging dot end is caught early (was 0.35)
wall_top   = arm_y + arm_h - finger_preload - 0.2;   // 5.5: 0.2 under the sheet ridges
comb_top   = floor_z;                   // kept for older checks: the floor level
comb_h     = wall_top - rest_z;
petg_fit   = 0.30;                      // per side, PETG prints holes small. The resin arms measure 1.1-1.2, not 1.0
min_wall   = 0.8;                       // thinner walls are dropped (two 0.4 lines)
head_d     = 6.0;                       // M2 pan head 4-5 mm + room
// --- plan ----------------------------------------------------------------
// Square, so it drops into the box one way up and reads unambiguously by hand.
// Sized in mech_layout.scad: 54mm sits inside the 58 x 56 base plate and still
// lands 2mm outside the Ø50 cam pocket on all four edges.
// comb_side, cam_pocket_diameter, standoff_* and comb_peg_xy are shared - see
// mech_layout.scad. This file used to keep its own copies "from base_plate.scad",
// which is a comment, not a link.
assert(!is_undef(comb_side) && !is_undef(cam_pocket_diameter)
       && !is_undef(standoff_x) && !is_undef(comb_peg_xy),
       "linkage_comb needs the shared footprint from mech_layout.scad");
corner_r     = 2.0;
cam_pocket_d = cam_pocket_diameter;
spigot_r     = cam_pocket_d / 2 - 0.35; // centres the comb in that pocket

// Pegs sit on the diagonal, so what matters is their RADIUS, not their x/y.
// At 19.0 they are r=26.9, clear of the Ø50 cam pocket, and far enough from the
// chamfered corner that the mark does not cut into one.
// The base-plate corner standoffs pass THROUGH the comb. At (26, 21) with Ø6 the
// standoff spans x 23..29 and y 18..24; the comb now runs to 27 in both, so the
// clearance is a bite out of each corner rather than a nick. Scallop them.
standoff_d   = standoff_diameter;
standoff_fit = 0.8;     // 0.4/side, generous - this is clearance, not a fit

peg_xy = comb_peg_xy;
peg_d  = 2.4; // M2 clearance; legacy variable name

mark_d   = 1.6;    // orientation dot
mark_h   = 0.5;
mark_pos = 5.0;    // in from the top-left corner, on both axes

$fn = 60;

module rounded_square(side, r, h) {
    hull() for (sx = [-1, 1], sy = [-1, 1])
        translate([sx * (side/2 - r), sy * (side/2 - r), 0]) cylinder(r = r, h = h);
}

module arm_asm(d) import(str("../assets/assembled_arm_", d, ".stl"));

// Plan shape of each arm, and of the part of it that hangs below the floor (the foot).
// Only the part of the arm inside the wall height. The hull of the WHOLE arm took in the
// 2.2 mm flange above the walls, so every slot was a wedge, 2.7 wide at the centre (R3 bug).
module arm_plan(d)  hull() projection() intersection() { arm_asm(d); translate([-50,-50,floor_z - 0.01]) cube([100,100,wall_top - floor_z + 0.02]); }
// Foot hole: ROUND and generous (2026-11-28). The tight 0.15 radial fit printed too small three
// times and the feet would not go in. The hole does not have to locate the arm: the wall slot
// above already holds it sideways and along its length, and the resin tile holds it from above.
// d 2.6 prints ~2.4 in PETG; the grown resin foot is ~1.6 x 1.3, 2.05 across its corner.
// The hole stops at the floor top, so it never notches the slot walls.
foot_hole_d = 2.6;   // kept for the record; no longer cut
// 2026-11-30, v3: the foot LOCATES THE ARM ALONG ITS LENGTH again. With 0.6 of play there the
// arm tipped like a seesaw: the dot end moves 2-3x what the foot slides, more than the 0.5 lift.
// The holes printed small because they were the first layers. The comb now prints UPSIDE DOWN,
// so the floor (and these holes) are the last layers and print true.
foot_fit_along  = 0.10;   // per side, along the arm: locates it. Fit strip 2026-11-30: the foot slid in all six (0.10-0.35) from the hole side
foot_fit_across = 0.45;   // per side, across the arm: the wall slot does that job
foot_lead       = 0.4;    // 45 degree chamfer at the entry (floor top): the foot finds the hole by itself
// The wall tops are the PRINTED BOTTOM, and the first layers squash wide: the fit test strip
// would not take the foot from that side. Every opening there gets a 45 degree chamfer.
bed_chamfer = 0.55;   // fit strip v4 2026-11-30: 0.55 took the foot every time, 0.40 stuck now and then
// Cuts a 45 degree chamfer: the convex 2D child is w wider per side at the face z and back to its
// own size w further in (s = -1: the material is below z, s = +1: above). Built as a minkowski sum
// with an 11-sided cone, turned 2.3 degrees, so its corner lines never fall on the hole's own
// corner edges (that left near-duplicate vertices and a non-watertight STL).
module chamfer_cut(z, w, s = -1) let(h = w + 0.22, r = h / cos(180 / 11)) minkowski() {
    translate([0, 0, z + s * (w + 0.02)]) linear_extrude(0.001) offset(delta = -0.02) children();
    if (s < 0) rotate(2.3) cylinder(h = h, r1 = 0, r2 = r, $fn = 11);
    else translate([0, 0, -h]) rotate(2.3) cylinder(h = h, r1 = r, r2 = 0, $fn = 11);
}
function arm_dir2(d) = let(v = dot_pos(d) - foot_pos(d)) v / norm(v);
module foot_pocket2d(d, grow = 0) let(a = arm_dir2(d), n = [-a[1], a[0]] * (foot_fit_across - foot_fit_along))
    hull() for (k = [-1, 1]) translate(n * k) offset(delta = foot_fit_along + grow) foot_plan(d);
module foot_plan(d) hull() projection() intersection() { arm_asm(d); translate([-50,-50,-5]) cube([100,100,floor_z + 5.001]); }

module orientation_dot() {   // engraved in the wall top, which is the printed bottom
    translate([-comb_side/2 + mark_pos, comb_side/2 - 1.5, wall_top - mark_h])
        cylinder(d = mark_d, h = mark_h + 1);
}

module outline2d() rounded_square2d(comb_side, corner_r);
module rounded_square2d(side, r) hull() for (sx = [-1, 1], sy = [-1, 1])
    translate([sx * (side/2 - r), sy * (side/2 - r)]) circle(r = r);
module holes2d() {   // screw-head counterbores; standoff cut-outs go through the whole part below
    for (sx = [-1, 1], sy = [-1, 1]) translate([sx * peg_xy, sy * peg_xy]) circle(d = head_d);
}
// Wall layer: the plate minus every arm slot, with slivers under min_wall removed.
module walls2d() intersection() { outline2d(); offset(r = min_wall/2) offset(delta = -min_wall/2) difference() {
    square(comb_side + 10, center = true);
    for (d = [1:6]) offset(delta = petg_fit) arm_plan(d);
    holes2d();
    circle(r = 2.4);   // the six arms meet here; no pins left between them
} }

module linkage_comb() {
    difference() {
        union() {
            translate([0, 0, rest_z]) linear_extrude(floor_z - rest_z) outline2d();
            translate([0, 0, floor_z]) linear_extrude(wall_top - floor_z) walls2d();
        }
        orientation_dot();
        // chamfer on every opening of the bed face (the wall tops)
        if (bed_chamfer > 0) {
            for (d = [1:6]) chamfer_cut(wall_top, bed_chamfer) offset(delta = petg_fit) arm_plan(d);
            for (sx = [-1, 1], sy = [-1, 1]) {
                chamfer_cut(wall_top, bed_chamfer) translate([sx * peg_xy, sy * peg_xy]) circle(d = head_d);
                chamfer_cut(wall_top, bed_chamfer) translate([sx * standoff_x, sy * standoff_y]) circle(d = standoff_d + standoff_fit);
            }
        }
        for (d = [1:6]) translate([0, 0, rest_z - 1]) linear_extrude(floor_z - rest_z + 1.01) foot_pocket2d(d);
        for (d = [1:6]) intersection() {   // kept inside the slot, so no ledge at the slot end
            chamfer_cut(floor_z, foot_lead) foot_pocket2d(d);
            translate([0, 0, floor_z - foot_lead - 0.1]) linear_extrude(foot_lead + 0.1) offset(delta = petg_fit - 0.02) arm_plan(d);
        }
        for (sx = [-1, 1], sy = [-1, 1]) {
            translate([sx * peg_xy, sy * peg_xy, rest_z - 0.1]) cylinder(d = peg_d, h = comb_h + 1);
            translate([sx * standoff_x, sy * standoff_y, rest_z - 0.1]) cylinder(d = standoff_d + standoff_fit, h = comb_h + 1);
        }
    }
}

// --- CHECKS ---------------------------------------------------------------
assert(comb_h > 4.0, str("comb only ", comb_h, "mm tall — a constant is undef"));
assert(floor_z > clear_z + 1.5, "floor too thin over the cam");
assert(clear_z > pin_lift, "comb underside would strike the cam bumps");
assert(comb_side/2 > cam_pocket_d/2, "comb does not reach past the cam pocket to rest on");
assert(peg_xy * sqrt(2) > cam_pocket_d/2 + 1,
       str("peg holes at r=", peg_xy*sqrt(2), " fall inside the Ø", cam_pocket_d, " cam pocket"));
assert(norm([comb_side/2 - mark_pos - peg_xy, comb_side/2 - mark_pos - peg_xy])
       > (mark_d + peg_d) / 2, "orientation dot overlaps the top-left peg hole");
assert(comb_side <= base_width - 1,
       str("comb ", comb_side, " overhangs a ", base_width, "mm plate"));
// The scallop must not eat so far in that it meets a foot pocket.
scallop_gap = min([for (d = [1:6])
    norm([standoff_x, standoff_y] - foot_pos(d))]) - (standoff_d + standoff_fit)/2 - pocket_l/2;
assert(scallop_gap > 1.0,
       str("standoff scallop comes within ", scallop_gap, "mm of a foot pocket"));

// assembled orientation for the checks; -D flip=true for the print file (upside down, wall tops on the bed)
flip = false;
if (is_undef(no_print)) { if (flip) translate([0, 0, wall_top]) rotate([180, 0, 0]) linkage_comb(); else linkage_comb(); }
