// Taller-lift cam, 2026-11-30. Same disc, hub, shaft bore and magnet pocket as braille_cam.scad;
// only the bumps are taller. Tracks from the restored generator (braille_cam_generator.scad):
//   variant "07"     : every track 0.7 lift
//   variant "07_06"  : tracks 0 and 1 (dots 5 and 4) 0.6, the other four 0.7 - gentler ramps where the arc is shortest
// The flat (dot down) height does not change, so no other part moves.
variant = "07";
src = variant == "07" ? "../assets/braille_cam_tracks_lift07.stl" : "../assets/braille_cam_tracks_lift07_inner06.stl";
module braille_cam_lift() difference() {
    union() {
        translate([0, 0, 6.5]) import(src);   // generator frame has the disc underside at z = 0
        translate([0, 17.35, 6.5]) cylinder(d = 8.24, h = 1.22, $fn = 30);
    }
    translate([0, 17.35, 6.49]) cylinder(d = 3.2, h = 1.61, $fn = 96);
}
braille_cam_lift();
