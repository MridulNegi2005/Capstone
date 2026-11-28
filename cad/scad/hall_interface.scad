// Candidate Hall interface: retained underside mount, explicit roof and gap.
include <mech_layout.scad>
assert(stack_repair_raise == 0, "Candidate only supports the default motor stack");
hall_body_w=4.1; hall_body_d=3.1; hall_body_t=1.6;
hall_fit=0.2; hall_floor_t=0.4; hall_air_gap=0.4;   // 0.2: press fit (PETG prints the pocket ~0.2 small), no retainer
// 2026-11-28: the sensor moved from the +Y side (90 deg) to +X (0 deg). At +Y its legs,
// solder and wires (19-20 mm, stiff) ran across the ULN2003. At +X they leave the pocket
// radially, bend down 2 mm out, and hang in free space beside the motor cup.
// The magnet stays at homing_mag_angle in the cam: the firmware homes 90 deg earlier.
hall_angle = 0;
hall_wire_w=4; hall_wire_d=0.8;
hall_pocket_x=homing_mag_r*cos(hall_angle);
hall_pocket_y=homing_mag_r*sin(hall_angle);
// 5 - 3.4 pocket - 0.4 roof = 1.2mm recess; body projects below base.
hall_underhang=0.5; // 0.4 body projection + 0.1 assembly allowance
function hall_island_height(repair_raise,plate_thickness)=0;
function hall_pocket_height(repair_raise,plate_thickness)=
    plate_thickness-cam_pocket_depth-hall_floor_t;
module hall_sensor_island(repair_raise,plate_thickness) {}
module hall_sensor_pocket(repair_raise,plate_thickness,plate_width) {
    depth=hall_pocket_height(repair_raise,plate_thickness);
    assert(depth>0 && plate_thickness-cam_pocket_depth-depth>=0.399);
    // body: legs leave its 4.1 mm edge, pointing radially outward
    translate([hall_pocket_x, hall_pocket_y, 0]) rotate(hall_angle) {
        translate([-(hall_body_d+hall_fit)/2, -(hall_body_w+hall_fit)/2, -0.1])
            cube([hall_body_d+hall_fit, hall_body_w+hall_fit, depth+0.1]);
        // leg slot: the sensor lies flat (it must face the magnet), so its legs leave horizontally.
        // The slot runs out to the plate edge; bend the legs down anywhere 2-10 mm from the body.
        translate([0, -hall_wire_w/2, -0.1]) cube([plate_width / 2 - homing_mag_r + 3, hall_wire_w, depth+0.1]);
    }
}
