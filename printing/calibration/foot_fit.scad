// Foot fit coupon: find the foot hole length (along the arm) that is snug but free.
// Six slots, 1.5 to 2.0 mm long, all 2.6 mm across. The number of dots beside each slot
// = its step: 1 dot = 1.5, 2 = 1.6 ... 6 = 2.0. Same 2 mm floor as the comb.
lens = [1.5, 1.6, 1.7, 1.8, 1.9, 2.0];
t = 2.0; pitch = 7;
difference() {
    translate([-4, -5, 0]) cube([pitch * 6 + 2, 10, t]);
    for (i = [0:5]) translate([i * pitch, 0, -1]) linear_extrude(t + 2) square([lens[i], 2.6], center = true);
}
for (i = [0:5]) for (k = [0:i]) translate([i * pitch - 2.5 + k * 1.0, -3.6, t]) cylinder(d = 0.7, h = 0.4, $fn = 12);
