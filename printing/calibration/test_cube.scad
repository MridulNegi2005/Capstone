// 20 mm calibration cube: measure X, Y and Z with a ruler or calipers (each should be 20.0 mm).
difference() {
    cube(20);
    translate([10, 0.6, 10]) rotate([90, 0, 0]) linear_extrude(1) text("X", size = 9, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
    translate([19.4, 10, 10]) rotate([90, 0, 90]) linear_extrude(1) text("Y", size = 9, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
    translate([10, 10, 19.4]) linear_extrude(1) text("Z", size = 9, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
}
