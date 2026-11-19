// =========================================================
// COMPONENT: ESP32 BRAIN POD — Switch Bar
// PRINTABLE PART 3 of 3. PETG, print lying on its back face (pockets up), no supports.
//
// Holds the three 6x6x5 tactile switches behind the three nav buttons.
// 1. Push each button through its front-wall hole from inside the pod.
// 2. Push each switch into a bar pocket, plunger out, legs through the two back slots.
// 3. Solder the wires on the legs behind the bar.
// 4. Slide the bar down the two shell rails until it rests on the floor.
// The bar sits 0.15 mm behind the button flanges; a press closes the switch.
// The bar is full height: the lid stops it from lifting out of the rails.
// =========================================================

include <esp32_pod_params.scad>

bar_d = bar_y1 - bar_y0;
bar_h = bar_top_z - pod_floor;

// assembled position: x/y as in the pod, z from the pod floor
module switch_bar() {
    difference() {
        translate([-bar_half, bar_y0, pod_floor]) cube([2 * bar_half, bar_d, bar_h]);
        for (nx = nav_x_positions) {
            translate([nx - sw_body/2, bar_y0 - 1, nav_z - sw_body/2]) cube([sw_body, sw_body_d + 0.1 + 1, sw_body]);
            for (sx = [-1, 1])
                translate([nx + sx * sw_leg_x - 0.8, bar_y0, nav_z - 3.4]) cube([1.6, bar_d + 1, 6.8]);
        }
        // window above the switches: less plastic, and a way through for the switch wires
        translate([-bar_half + 4, bar_y0 - 1, nav_z + 7]) cube([2 * bar_half - 8, bar_d + 2, bar_top_z - 3 - nav_z - 7]);
    }
}

module switch_bar_print() translate([0, 0, bar_y1]) rotate([-90, 0, 0]) switch_bar();

switch_bar_print();
