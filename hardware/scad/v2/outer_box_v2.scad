// OUTER BOX v2 - an empty shell for the v2 electronics sled.
//
// Changes from v1:
//   * no motor cup, board holders, wire hook or floor gutters: the motor, the boards
//     and the motor seat all sit on the removable sled (electronics_sled_v2.scad);
//   * the motor turns 90 degrees on the sled, so its wire block points at the front
//     wall and both pogo walls are clear;
//   * above each pogo pocket a 2.1 mm groove runs up to the rim. The pogo connector
//     rides down it on the yoke's spring arms and clicks out into the window.
//
// Unchanged, so v1 and v2 cells dock together and share every part above:
//   68 x 68 x 54 shell, 4 mm walls and floor, corner posts at (+-26, +-21) with
//   M2.5 inserts at z 41, pogo windows and pockets at z 15.5, chevron and ridge.
include <../dock_interface.scad>

shell     = 68;
wall_h    = 54;
wall_t    = 4;
floor_t   = 4;
inner     = shell - 2 * wall_t;            // 60
post_xy   = [26, 21];
post_d    = 7.8;
post_top  = 41;                            // base plate underside
insert_d  = 3.5;
insert_depth = 5.5;
pilot_d   = 2.3;

groove_l  = pogo_pocket_l + 0.2;           // the connector ear plate (27.0) slides in it
groove_d  = pogo_pocket_d + 0.05;          // 0.05 past the pocket floor: coincident faces leave slivers
groove_z0 = dock_center_z + pogo_pocket_w / 2 - 0.5;   // overlaps the pocket top

$fn = 60;

module rounded_box(l, w, h, r) hull() for (sx = [-1, 1], sy = [-1, 1])
    translate([sx * (l / 2 - r), sy * (w / 2 - r), 0]) cylinder(r = r, h = h);

// post plus a wedge into the box corner, so the post stands braced by both walls
module corner_post2d(sx, sy) hull() {
    translate([sx * post_xy[0], sy * post_xy[1]]) circle(d = post_d);
    translate([sx * inner / 2, sy * inner / 2]) square(1, center = true);   // reaches into both walls
}

module front_chevron_groove() {
    translate([0, -shell / 2 + 1.2, wall_h + 4 - 22]) rotate([90, 0, 0]) linear_extrude(1.3)
        polygon([[-8, 0], [0, 8], [8, 0], [8, 4.2], [0, 12.2], [-8, 4.2]]);
}

module outer_box_v2() {
    difference() {
        rounded_box(shell, shell, wall_h, 3.0);
        translate([0, 0, floor_t]) rounded_box(inner, inner, wall_h, 1.0);
        for (s = [-1, 1]) {
            translate([s * shell / 2, 0, dock_center_z]) dock_pogo_cutout(wall_t, s);
            // snap-in groove above the pocket, open at the rim
            translate([s > 0 ? inner / 2 - 0.01 : -inner / 2 - groove_d, -groove_l / 2, groove_z0])
                cube([groove_d + 0.01, groove_l, wall_h]);
        }
        // dock magnets, 8 x 1 mm, two per pogo face beside the window (same pockets as the v1 box and the pod)
        if (dock_use_separate_magnets) for (s = [-1, 1], my = [-dock_mag_y, dock_mag_y])
            translate([s * (shell / 2 + 0.01), my, dock_mag_z]) teardrop_magnet_pocket(-s);
        front_chevron_groove();
    }
    for (sx = [-1, 1], sy = [-1, 1]) difference() {
        translate([0, 0, floor_t - 0.1]) linear_extrude(post_top - floor_t + 0.1) corner_post2d(sx, sy);
        translate([sx * post_xy[0], sy * post_xy[1], floor_t + 3]) cylinder(d = pilot_d, h = post_top);
        translate([sx * post_xy[0], sy * post_xy[1], post_top - insert_depth]) cylinder(d = insert_d, h = insert_depth + 1, $fn = 30);
    }
    translate([0, -shell / 2 + 1.42, 5]) rotate([45, 0, 0]) cube([20, 2, 2], center = true);
}

outer_box_v2();
