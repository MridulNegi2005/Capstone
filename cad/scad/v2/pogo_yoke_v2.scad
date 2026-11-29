// POGO YOKE v2 - the inverted U that carries both pogo connectors on spring arms.
// The geometry lives in electronics_sled_v2.scad (it shares the column and rail
// positions with the sled). This file prints the yoke only, upside down on its rails.
no_print = true;
include <electronics_sled_v2.scad>

n = 2;   // -D n=1 for one side
print_yoke_v2(n);
