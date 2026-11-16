// PETG temperature tower: one 8 mm block per temperature, hottest at the bottom.
// Each block: two posts joined by a 10 mm bridge, a 45 degree overhang on the right,
// and its temperature engraved on the front.
temps = [250, 245, 240, 235, 230, 225];
base_h = 1.0; blk_h = 8; depth = 10;
module block(t) difference() {
    union() {
        cube([8, depth, blk_h]);                               // left post
        translate([18, 0, 0]) cube([8, depth, blk_h]);         // right post
        translate([8, 0, blk_h - 1.4]) cube([10, depth, 1.4]); // bridge
        translate([26, 0, 0]) hull() {                         // 45 degree overhang
            cube([0.01, depth, blk_h]); translate([0, 0, blk_h - 0.01]) cube([blk_h - 1, depth, 0.01]);
        }
    }
    translate([1.2, -0.01, 2.2]) rotate([90, 0, 0]) mirror([0, 0, 1])
        linear_extrude(0.6) text(str(t), size = 3.6, font = "Liberation Sans:style=Bold");
}
translate([-2, -2, 0]) cube([37, depth + 4, base_h]);
for (i = [0:len(temps) - 1]) translate([0, 0, base_h + i * blk_h]) block(temps[i]);
