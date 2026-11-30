// Foot-fit test for comb v3, 2026-11-30. One block = the comb's own wall + floor round the
// dot-6 foot, cut from linkage_comb.scad, printed UPSIDE DOWN like the comb so the foot hole is
// in the last layers. Built six times with -D foot_fit_along and -D marks (engraved dots = variant).
// The six blocks are joined by a 2 x 1.6 bar along the back (the slots open at the front): joined in the build step.
// Push the dot-6 arm's foot in from the wall side; the arm hangs out over the edge.
no_print = true;
include <../../cad/scad/linkage_comb.scad>
marks = 1;
blk = 9;
module block() difference() {
    intersection() {
        linkage_comb();
        translate([foot_pos(6)[0] - blk / 2, foot_pos(6)[1] - blk / 2, 0]) cube([blk, blk, 20]);
    }
    // variant marks on the floor underside (the printed top), along one edge
    for (i = [0:marks - 1]) translate([foot_pos(6)[0] - blk / 2 + 1.2 + i * 1.3, foot_pos(6)[1] + blk / 2 - 1.2, rest_z - 0.01]) cylinder(d = 0.8, h = 0.4, $fn = 16);
}
translate([0, 0, wall_top]) rotate([180, 0, 0]) translate([-foot_pos(6)[0], -foot_pos(6)[1], 0]) block();
