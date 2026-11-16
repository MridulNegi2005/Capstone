// One layer (0.2 mm) squares at the four corners and the centre of the 220 x 220 bed.
for (p = [[25, 25], [175, 25], [25, 175], [175, 175], [100, 100]]) translate([p[0], p[1], 0]) cube([20, 20, 0.2]);
