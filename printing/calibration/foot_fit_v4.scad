// Foot-fit test v4 for the comb, 2026-11-30. The v3 strip showed that the 0.10 along-arm fit
// takes the foot from the hole side, but the bed-side openings came out too small. v4 keeps the
// 0.10 fit and tests the entry: which way up the comb prints, and how wide the first layers are.
//   up = 0: upside down like 8_comb (wall tops on the bed), chamfer on the arm slot.
//   up = 1: right way up (floor on the bed), chamfer on the foot hole exit.
// Both have the 45 degree chamfer where the foot drops from the slot into its hole.
// Built six times with -D up, -D chamfer, -D marks and -D bed_chamfer (= chamfer when up = 0, else 0:
// a reassignment here would run before up is set); fused side by side into one strip in the build step.
// Push the dot-6 arm in the way it goes into the box: foot first, from the wall side.
no_print = true;
include <../../cad/scad/linkage_comb.scad>
up = 0;
chamfer = 0.4;
marks = 1;
blk = 9;
mark_xy = [-blk / 2 + 1.2, up ? -blk / 2 + 1.2 : blk / 2 - 1.2];   // on solid wall either way up
module block() difference() {
    intersection() {
        linkage_comb();
        translate([foot_pos(6)[0] - blk / 2, foot_pos(6)[1] - blk / 2, 0]) cube([blk, blk, 20]);
    }
    if (up) chamfer_cut(rest_z, chamfer, 1) foot_pocket2d(6);
    // variant marks on the printed top face
    for (i = [0:marks - 1]) translate([foot_pos(6)[0] + mark_xy[0] + i * 1.3, foot_pos(6)[1] + mark_xy[1], up ? wall_top - 0.4 : rest_z - 0.01])
        cylinder(d = 0.8, h = 0.41, $fn = 16);
}
if (up) translate([-foot_pos(6)[0], -foot_pos(6)[1], -rest_z]) block();
else translate([0, 0, wall_top]) rotate([180, 0, 0]) translate([-foot_pos(6)[0], -foot_pos(6)[1], 0]) block();
