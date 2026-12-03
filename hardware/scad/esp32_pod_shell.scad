// =========================================================
// COMPONENT: ESP32 BRAIN POD — Shell Body
// Revision 3.0 — Matching Brick + Horizontal Socket Mount
// Updated 2026-05-31
//
// PRINTABLE PART 1 of 3. Pair with esp32_pod_lid.scad and esp32_pod_switch_bar.scad.
//
// Pod is 68 x 68 x 58 with the lid, the same as a cell.
// Inside: a snap-in holder for the ESP32 DevKit (pins down, Dupont plugs on the pins),
// two rails for the switch bar behind the buttons, and three corner posts for the lid
// screws. Assembly: buttons through the front wall from inside, switch bar down the
// rails, ESP32 pressed into its hooks, lid on. The lid stops the switch bar from
// lifting. Cell wires leave through the dock window.
//
// Print orientation: upright (open top facing up).
// Material: PETG.
// =========================================================

include <esp32_pod_params.scad>

shell_h = pod_height - lid_h;
assert(pod_wall == dock_wall_t,
       "Pod wall and shared dock receiver wall thickness have drifted");

// --- CUTOUT MODULES ---

module shell_internal_cavity() {
    translate([0, 0, pod_floor])
        pod_rounded_box(pod_int_length, pod_int_width, shell_h, pod_fillet - 1);
}

module usb_cutout() {
    translate([-pod_length/2 - 1, -usb_w/2, usb_z])
        cube([pod_wall + 2, usb_w, usb_h]);
}

module nav_d2d(d, flat) intersection() { circle(d = d, $fn = 48); translate([-d, -flat]) square([2 * d, 2 * d]); }

module nav_button_holes() {
    for(nx = nav_x_positions)
        translate([nx, -pod_width/2 + pod_wall + 1, nav_z]) rotate([90, 0, 0])   // local +z = outward, local +y = up
            linear_extrude(pod_wall + 2) nav_d2d(nav_hole_dia, nav_hole_flat);
}

module dock_receiver_cutout() {
    // Through service receiver. It is deliberately contact-agnostic until a
    // measured, current-rated flush cartridge is selected.
    translate([pod_length/2, 0, pogo_z_from_bot])
        dock_pogo_cutout(pod_wall, 1);
}

module magnet_pockets() {
    // Cell -X face = N/S; pod +X face = S/N → attract when docked
    // v6.1: 8.4×1.2mm teardrop pockets for the real 8×1mm magnets (see params)
    if (dock_use_separate_magnets)
    for(my = mag_y_positions)
        translate([pod_length/2 + 0.01, my, mag_z])
            teardrop_magnet_pocket(-1);
}

module antenna_grille() {
    for(i = [0 : antenna_slot_count - 1]) {
        y_pos = -((antenna_slot_count - 1) * (antenna_slot_w + 2)) / 2
                + i * (antenna_slot_w + 2);
        translate([pod_length/2 - pod_wall - 1,
                   y_pos - antenna_slot_w/2,
                   shell_h/2 - antenna_slot_h/2])
            cube([pod_wall - antenna_wall + 1, antenna_slot_w, antenna_slot_h]);
    }
}

// --- INTERIOR FEATURE MODULES ---

// Board holder: at each board corner, a support under the board end, a side stop, and
// a snap hook. Push the board straight down: the hooks bend out and click over the
// board top. To remove it, bend the two hooks of one end outward.
module board_holder() {
    t = board_hook_t; top = board_under_z + 1.6;
    for (e = [-1, 1], sy = [-1, 1]) {
        ex = devkit_x_offset + e * devkit_length/2;   // board end face
        mirror([e < 0 ? 1 : 0, 0, 0]) mirror([0, sy < 0 ? 1 : 0, 0])
        translate([e < 0 ? -ex : ex, 0, 0]) {     // local: board end at x = 0, board on x < 0
            y0 = board_hook_y[0]; y1 = board_hook_y[1];
            translate([-board_end_rest, y0, pod_floor - 0.1]) cube([board_end_rest - 0.3, y1 - y0, board_under_z - pod_floor + 0.1]);   // support; 0.55 slot to the hook
            translate([-0.5, y0, pod_floor - 0.1]) cube([0.8, y1 - y0, 13 - pod_floor + 0.1]);   // joins support and hook below z = 13
            translate([-board_end_rest, devkit_width/2 + board_side_gap, pod_floor - 0.1]) cube([board_end_rest, 1.6, top + 1 - pod_floor + 0.1]);   // side stop
            translate([0.25, y0, pod_floor - 0.1]) cube([t, y1 - y0, top + 0.15 + 1.4 - pod_floor + 0.1]);   // hook arm, free above z = 13
            translate([0, 0, top + 0.15]) hull() {   // lip with a ramp on top
                translate([-board_hook_lip, y0, 0]) cube([board_hook_lip + 0.25 + 0.01, y1 - y0, 0.4]);
                translate([0.25, y0, 1.4 - 0.01]) cube([0.01, y1 - y0, 0.01]);
            }
        }
    }
}

// Two rails rise from the floor beside the outer buttons. The switch bar slides down
// their slots from the top and rests on the floor. A button press pushes the bar back
// against the slot rear faces.
module switch_bar_rails() {
    top = rail_top_z;
    for (sx = [-1, 1]) mirror([sx < 0 ? 1 : 0, 0, 0])
        difference() {
            translate([rail_in_x, pod_y_in - 0.1, pod_floor - 0.1])
                cube([pod_int_length/2 - rail_in_x + 0.2, bar_y1 + 2.5 - pod_y_in, top - pod_floor + 0.1]);
            translate([rail_in_x - 1, bar_y0 - bar_fit, pod_floor])
                cube([bar_half + bar_fit - rail_in_x + 1, bar_y1 - bar_y0 + 2 * bar_fit, top]);
        }
}

// Full-height corner posts for the lid screws, merged into both walls.
module lid_screw_posts() {
    for (p = lid_screw_xy) {
        sx = sign(p[0]); sy = sign(p[1]);
        difference() {
            hull() {
                translate([p[0], p[1], pod_floor - 0.1]) cylinder(d = lid_post_d, h = shell_h - pod_floor + 0.1, $fn = 48);
                translate([sx * (pod_int_length/2 + 0.5) - 0.5, sy * (pod_int_width/2 + 0.5) - 0.5, pod_floor - 0.1])
                    cube([1, 1, shell_h - pod_floor + 0.1]);
            }
            translate([p[0], p[1], shell_h - insert_m2_depth]) cylinder(d = insert_m2_dia, h = insert_m2_depth + 1, $fn = 32);
            translate([p[0], p[1], shell_h - insert_m2_depth - 8]) cylinder(d = lid_boss_tap, h = 9, $fn = 24);
        }
    }
}

module lid_locating_lip() {
    translate([0, 0, shell_h])
        difference() {
            pod_rounded_box(pod_int_length + 2 * 1.0,
                            pod_int_width  + 2 * 1.0, 1.0, pod_fillet - 1);
            translate([0, 0, -0.01])
                pod_rounded_box(pod_int_length - 0.4,
                                pod_int_width  - 0.4, 1.1, pod_fillet - 1.5);
        }
}

// v6.1: the P/S/N braille labels (1.4mm dots) were REMOVED — they printed as mush on
// FDM (raised features <2.5mm fail on a 0.4mm nozzle). Replaced by count-coded grooves
// below: 1 groove = Prev, 2 = Select, 3 = Next. Real braille lives on the resin nav caps.
module nav_count_grooves() {
    // Vertical grooves engraved into the front wall ~9mm below each nav hole.
    // Each groove: 1.2mm wide × 1mm deep × 6mm tall, 3mm apart — bold enough to
    // print cleanly and feel distinctly even through PETG layer texture.
    groove_z = nav_z - 12;   // groove bottom; clears the 8mm cap flange above
    counts = [1, 2, 3];      // Prev / Select / Next
    for(i = [0 : 2]) {
        n = counts[i];
        for(g = [0 : n - 1]) {
            gx = nav_x_positions[i] + (g - (n - 1) / 2) * 3;
            translate([gx - 0.6, -pod_width/2 - 0.01, groove_z])
                cube([1.2, 1.01, 6]);
        }
    }
}

// --- MAIN SHELL MODULE ---

module esp32_pod_shell() {
    union() {
        difference() {
            pod_rounded_box(pod_length, pod_width, shell_h, pod_fillet);

            shell_internal_cavity();
            // no USB opening: the DC jack powers the pod; flash the board before it goes in
            // no rear wire opening: the cell wires pass through the dock window on +X
            nav_button_holes();
            dock_receiver_cutout();
            magnet_pockets();
            // antenna_grille(); // removed: overlapped pogo recess, leaving 0.5mm skin
            nav_count_grooves();  // 1/2/3 grooves under Prev/Select/Next (v6.1)
        }

        // Positive interior features
        board_holder();       // DevKit on its own pins, held by four snap hooks
        switch_bar_rails();   // the switch bar (esp32_pod_switch_bar.scad) slides into these
        // v6.2: lid_locating_lip() REMOVED — the new over-cap lid locates with an outer
        // ±Y skirt, so the inner lip is redundant and would foul the skirt. Module kept
        // below (unused) for reference.
        lid_screw_posts();
    }
}

// --- RENDER ---
esp32_pod_shell();
