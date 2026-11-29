// ELECTRONICS SLED v2 + POGO YOKE v2 - everything below the base plate, built on the
// table and lowered into outer_box_v2 as one unit.
//
// SLED (prints floor down):
//   * a floor that fills the box, notched round the four corner posts;
//   * the motor cradle: a cup with solid front and back walls. The motor turns 90 degrees from v1, so
//     its wire block points at the front (-Y) wall. The shaft stays on the box axis,
//     so the cam, comb, base plate and top plate do not change;
//   * the MCP23017 lies flat UNDER the motor, between the legs, parts up;
//   * the ULN2003 stands against the back (+Y) wall, chip side toward the motor;
//   * four columns that carry the yoke.
//   Both boards push onto pegs in their corner holes and click under side hooks.
//
// YOKE (prints rails down): two rails across the top, and at each end two spring arms
// that carry a pogo connector (the "inverted U"). Lowering the sled, the connectors
// ride down the box grooves with the arms bent 1.9 mm inward, then click out into the
// windows. Two tabs on the front rail hold the motor ears down.
// Remove: press both pogo faces in from outside and lift by the rails.
//
// Mirror-symmetric about x = 0.
include <../electronics_envelopes.scad>
include <../motor_spec.scad>
include <../dock_interface.scad>

// --- shared heights (same stack as v1) --------------------------------------
box_floor  = 4.0;
sled_t     = 1.6;
st         = box_floor + sled_t;           // 5.6, sled top
cam_hub_z  = 36.5;                         // cam hub bottom = ring top, same stack as v1
// Can bottom. On the 0.2 mm layer grid; a sheet of paper (0.1 mm) under the can puts
// the ring top at cam_hub_z. 1.4 mm lower than v1 because the owned motor's ring is 3.25 tall.
mot_seat   = floor((cam_hub_z - motor_boss_h - motor_can_h - 0.1 - box_floor) / 0.2 + 0.001) * 0.2 + box_floor;   // 14.0
ear_top    = mot_seat + 0.1 + motor_can_h; // 33.25
base_under = 41.0;
hall_keep_z = 39.2;                        // nothing above this under the base plate (the Hall sensor projects to 40.6)
inner      = 60;
gap        = 0.4;                          // sled to walls

can_c  = [0, -motor_shaft_off];            // can centre: the shaft stays at the origin
ring_r = [motor_can_dia / 2 + 0.3, motor_can_dia / 2 + 3.0];   // 0.3 round the can (PETG prints it ~0.1 small): snug, not loose
ring_h = 9.0;                              // cup grips 9 mm of the 19 mm can (was 4)
blk_w  = motor_wire_block_w + 0.6;         // wire block notch, 15.2: 0.3 each side (the block widens a little near the can)
ledge_r = motor_can_dia / 2 - 1.5;         // the can bottom rests on this ledge
win_y   = 10.75;                           // side window half width: MCP board is 20 wide

// --- boards ------------------------------------------------------------------
pcb_t = pcb;
uln = [35, 32];                            // board size
uln_hole_in = 2.2;                         // MEASURED
uln_hole_d  = 3.0;                         // MEASURED 2026-11-28: the holes are 3.0 (2.2 was wrong)
uln_y  = 21.5;                             // board mid-plane: plug clears the can, mount behind it
uln_z0 = st + 1.0;                         // 6.6
mcp = [31, 20];
mcp_hole_in = 1.65;                        // MEASURED
mcp_hole_d  = 2.0;
mcp_z0 = mot_seat - 0.66 - 5.54 - pcb;     // 6.2: parts top 0.66 under the can
pad_t = 2.0; bar_t = 3.4; pw = 3.4;
uln_pw  = 4.6;                             // ULN bars: wider and thicker than the first sled, which snapped
uln_peg = [uln_hole_d - 0.2, uln_hole_d - 0.6];   // 2.8 root (snug in the 3.0 hole), 2.4 tip to lead the board on
mcp_win = [mcp[0] / 2 - 1.9, mcp[1] / 2 + 0.1];   // floor window half sizes: the MCP solder side (2.0 deep) hangs into it
peg_len = 1.2;
hook_t = 1.2; hook_gap = 0.4; hook_lip = 0.7; hook_h = 5.0; hook_play = 0.1;   // lip 0.1 over the board face: holds it hard on its pads, no rattle

// --- yoke --------------------------------------------------------------------
col_xy   = [23, 10.0];                     // clears the motor ears
col_w    = 4.5;                            // round columns with a cone foot (3.0 square snapped)
col_pin  = 2.4;                            // pin into the yoke
pin_h    = 3.0;                            // yoke can rise 2.2 before the base plate stops it; the pins stay engaged
rail_z   = 36.8;                           // ULN plug tops out at 36.6
rail_t   = 2.3;                            // top 39.1, under the base plate
rail_y   = [8.5, 11.8];                    // 3.3 wide (was 2.0); ULN parts start at 12.2
arm_x    = [27.8, 29.6];                   // spring arms 1.8 thick (was 1.2): about 1.4 % strain at the 1.9 mm bend
pad_x    = [29.6, 30.0];                   // pushes the connector ear plate into its pocket
car_z    = [11.0, 19.5];                   // 2.0 bar under the tail window, 1.5 over it
car_y    = 13.5;                           // 27.0 wide: the box groove is 27.6 (28.0 had to be cut to go in)
tail_win = [6.5, 2.0];                     // pin tails only (10.16 across); the 20 mm magnet boss must NOT fit, so it cannot go in backwards

$fn = 40;

function holes(sz, inset) = [for (sx = [-1, 1], sy = [-1, 1]) [sx * (sz[0] / 2 - inset), sy * (sz[1] / 2 - inset)]];

module corner_notch2d(sx, sy) offset(r = gap) hull() {
    translate([sx * 26, sy * 21]) circle(d = 7.8);
    translate([sx * (inner / 2 - 0.5), sy * (inner / 2 - 0.5)]) square(1, center = true);
}

module floor2d() difference() {
    offset(r = 1) offset(delta = -1) square(inner - 2 * gap, center = true);
    for (sx = [-1, 1], sy = [-1, 1]) corner_notch2d(sx, sy);
}

// --- motor cradle ------------------------------------------------------------
// A cup with two solid walls, front and back, from the sled floor to the ring top.
// The ring holds the can sides. Below the can a 1.5 mm ledge carries the can bottom.
// Full-height side windows (+X and -X) let the MCP board drop in from above and
// let its wires out. Above the ledge, the front wall has a gap for the wire block.
module cradle() translate([can_c[0], can_c[1], 0]) difference() {
    translate([0, 0, st - 0.01]) cylinder(r = ring_r[1], h = mot_seat + ring_h - st + 0.01, $fn = 96);
    translate([0, 0, mot_seat]) cylinder(r = ring_r[0], h = ring_h + 1, $fn = 96);
    translate([0, 0, st - 1]) cylinder(r = ledge_r, h = mot_seat - st + 1.01, $fn = 96);
    translate([-ring_r[1] - 1, -win_y, st - 1]) cube([2 * ring_r[1] + 2, 2 * win_y, 30]);
    translate([-blk_w / 2, -ring_r[1] - 1, mot_seat]) cube([blk_w, ring_r[1] + 1 - win_y + 0.01, ring_h + 1]);   // wire block notch
}

// --- MCP: flat under the motor, parts up --------------------------------------
module mcp_mount() {
    for (h = holes(mcp, mcp_hole_in)) translate([h[0] + can_c[0], h[1] + can_c[1], 0]) {
        translate([-pw / 2, -pw / 2, st - 0.01]) cube([pw, pw, mcp_z0 - st + 0.01]);
        translate([0, 0, mcp_z0 - 0.01]) cylinder(d1 = mcp_hole_d - 0.3, d2 = mcp_hole_d - 0.7, h = peg_len + 0.01);
    }
    // hooks on the short edges, at the hole rows
    for (sx = [-1, 1], h = holes(mcp, mcp_hole_in)) if (sign(h[0]) == sx) {
        xa = sx * (mcp[0] / 2 + hook_gap);
        xb = xa + sx * hook_t * 0.8;
        zt = mcp_z0 + pcb_t + hook_play;
        y0 = h[1] + can_c[1] - hook_h / 2;
        translate([min(xa, xb), y0, st - 0.01]) cube([abs(xb - xa), hook_h, zt + 0.8 - st + 0.01]);
        hull() {
            translate([min(xa, sx * (mcp[0] / 2 - hook_lip)), y0, zt]) cube([abs(xa - sx * (mcp[0] / 2 - hook_lip)) + 0.01, hook_h, 0.01]);
            translate([min(xa, xb), y0, zt + 0.8]) cube([abs(xb - xa), hook_h, 0.01]);
        }
    }
}

// --- ULN2003: board in the XZ plane near the back wall, chip side toward -Y -----------
// Mounted from its solder side, like v1: the corner pads touch only the hole areas,
// because the IN1-4 and power headers run along the side edges of the chip side.
module uln_mount() {
    yf = uln_y - pcb_t / 2;                // front (chip) face
    yb = uln_y + pcb_t / 2;                // back (solder) face
    y_bar = yb + pad_t;                    // bar starts behind the pads
    for (sx = [-1, 1]) {
        x = sx * (uln[0] / 2 - uln_hole_in);
        translate([x - uln_pw / 2, y_bar - 0.01, st - 0.01]) cube([uln_pw, bar_t + 0.01, uln_z0 + uln[1] - st]);
        // gusset from the back of the bar down to the floor
        hull() {
            translate([x - uln_pw / 2, y_bar + bar_t - 0.01, st - 0.01]) cube([uln_pw, 0.01, 12]);
            translate([x - uln_pw / 2, inner / 2 - gap - 0.6, st - 0.01]) cube([uln_pw, 0.01, 0.6]);
        }
        for (hz = [uln_z0 + uln_hole_in, uln_z0 + uln[1] - uln_hole_in]) {
            z0 = max(hz - 2.5, uln_z0); z1 = min(hz + 2.5, uln_z0 + uln[1]);
            translate([x - pw / 2, yb, z0]) cube([pw, pad_t + 0.01, z1 - z0]);   // pads stay narrow: they touch only the hole area
            translate([x, yb + 0.01, hz]) rotate([90, 0, 0]) cylinder(d1 = uln_peg[0], d2 = uln_peg[1], h = peg_len + 0.01);
            // hook: root on the back of the bar, arm past the board edge, lip over the chip face
            xa = sx * (uln[0] / 2 + hook_gap);
            xb = xa + sx * hook_t;
            yl = yf - hook_play;
            hz0 = max(hz - hook_h / 2, uln_z0); hz1 = min(hz + hook_h / 2, uln_z0 + uln[1]);
            translate([min(x + sx * uln_pw / 2, xb), y_bar + bar_t - 1.0, hz0]) cube([abs(xb - (x + sx * uln_pw / 2)), 1.0, hz1 - hz0]);
            translate([min(xa, xb), yl - 1.0, hz0]) cube([hook_t, y_bar + bar_t - (yl - 1.0), hz1 - hz0]);
            hull() {
                translate([min(xa, sx * (uln[0] / 2 - hook_lip)), yl - 0.01, hz0]) cube([abs(xa - sx * (uln[0] / 2 - hook_lip)) + 0.01, 0.01, hz1 - hz0]);
                translate([min(xa, xb), yl - 1.0, hz0]) cube([hook_t, 0.01, hz1 - hz0]);
            }
        }
    }
}

module columns() {
    for (sx = [-1, 1], sy = [-1, 1]) translate([sx * col_xy[0], sy * col_xy[1], 0]) {
        translate([0, 0, st - 0.01]) cylinder(d = col_w, h = rail_z - st + 0.01);
        translate([0, 0, st - 0.01]) cylinder(d1 = col_w + 4, d2 = col_w, h = 4);
        translate([0, 0, rail_z - 0.01]) cylinder(d = col_pin, h = pin_h);
    }
}

module electronics_sled_v2() {
    difference() {
        union() {
            translate([0, 0, box_floor]) linear_extrude(sled_t) floor2d();
            cradle();
        }
        // window for the MCP solder side; the four pads stay as islands joined to the floor outboard
        difference() {
            translate([can_c[0] - mcp_win[0], can_c[1] - mcp_win[1], box_floor - 1]) cube([2 * mcp_win[0], 2 * mcp_win[1], sled_t + 1.01]);
            for (h = holes(mcp, mcp_hole_in)) translate([h[0] + can_c[0] - (pw + 0.6) / 2 + (h[0] > 0 ? 0 : -3), h[1] + can_c[1] - (pw + 0.6) / 2, box_floor - 2])
                cube([pw + 0.6 + 3, pw + 0.6, sled_t + 3]);
        }
    }
    mcp_mount();
    uln_mount();
    columns();
}

// --- yoke: two identical side pieces -----------------------------------------
// Each side prints LYING ON ITS OUTER FACE, so the layers run along the spring arms
// (the first yoke printed upright and snapped where the arms met the carrier).
// Each piece: the pogo carrier, two spring arms, and a shelf strip on top of each arm
// that sits on a column pin.
// v3 changes:
//   * PRELOAD. The outer face is built 0.7 outboard of the wall face, so a seated
//     yoke bends the arms 0.7 and holds the connector hard in its pocket (about 4 N a side).
//   * The top is LOCKED. A wedge on each shelf meets the base plate underside, so a push
//     on the connector bends the arms instead of tipping the piece on the column tops.
//   * A SEAT. The back of the ear plate is flat; the magnet boss is on the FRONT. The plate
//     is glued flat on the carrier's OUTER face, boss pointing at the wall. Two engraved
//     lines on that face mark the plate's top and bottom edges; the wall pocket centres it.
//     The window behind takes only the pin tails, so the boss cannot go in the wrong way.
//   * A chamfer on the carrier bottom edge, the end that meets the box rim first.
groove_w_box = pogo_pocket_l + 0.2;      // outer_box_v2 groove_l, 27.6
preload  = 1.1;                            // free outer face 31.1; seated it rests on the wall face at 30.0 (0.4 of it goes in the pin hole slack)
frame_x  = [30.0 + preload - 1.8, 30.0 + preload];   // arms and carrier, 1.8 thick (was 1.5)
arm_w    = [7.0, 13.0];                    // arm span in y, each side
shelf_x  = 19.0;                           // shelf strip inner end
shelf_y  = [6.5, 13.0];
col_hole = col_pin + 0.8;                  // 3.2: the 2.7 hole would not go over the printed column pins
lock_x   = [shelf_x, 20.3];                // wedge top; it clears the column pin hole
lock_top = base_under + 0.1;               // 0.1 squeeze when the base plate is screwed down
lock_wedges = false;                       // 2026-11-30: the top frame locks the shelves and carries the Hall sensor
car_cham = 1.0;
scr_clear = 1.8;                           // M1.6 clearance; the ear plate's 1.5 holes take the thread
scr_head  = 3.4;                           // M1.6 pan head 3.0 + 0.4
scr_cbore = 0.8;                           // leaves 1.0 of carrier under the head: 1.0 + 2.0 plate = M1.6 x 3
module yoke_side(bend = 0) {
    sh = -bend;                            // carrier offset in x; the arms lean between it and the shelf
    difference() {
        union() {
            translate([sh, 0, 0]) hull() {
                translate([frame_x[0], -car_y, car_z[0] + car_cham]) cube([frame_x[1] - frame_x[0], 2 * car_y, car_z[1] - car_z[0] - car_cham]);
                translate([frame_x[0], -car_y, car_z[0]]) cube([frame_x[1] - frame_x[0] - car_cham, 2 * car_y, 0.01]);
            }
            for (sy = [-1, 1]) {
                y0 = sy > 0 ? arm_w[0] : -arm_w[1];
                hull() {
                    translate([frame_x[0] + sh, y0, car_z[1] - 0.01]) cube([frame_x[1] - frame_x[0], arm_w[1] - arm_w[0], 0.01]);
                    translate([frame_x[0], y0, rail_z + rail_t - 0.01]) cube([frame_x[1] - frame_x[0], arm_w[1] - arm_w[0], 0.01]);
                }
                ys = sy > 0 ? shelf_y[0] : -shelf_y[1];
                translate([shelf_x, ys, rail_z]) cube([frame_x[0] - shelf_x + 0.01, shelf_y[1] - shelf_y[0], rail_t]);
                // wedge: 45 degree back so it prints without support (off when the frame locks the shelves)
                if (lock_wedges) translate([0, ys + 0.5, 0]) rotate([90, 0, 0]) translate([0, 0, -(shelf_y[1] - shelf_y[0] - 1)])
                    linear_extrude(shelf_y[1] - shelf_y[0] - 1) polygon([[lock_x[0], rail_z + rail_t - 0.01], [lock_x[1] + lock_top - rail_z - rail_t, rail_z + rail_t - 0.01], [lock_x[1], lock_top], [lock_x[0], lock_top]]);
            }
        }
        for (sy = [-1, 1]) translate([col_xy[0], sy * col_xy[1], rail_z - 1]) cylinder(d = col_hole, h = rail_t + 5, $fn = 32);
        translate([sh, 0, 0]) {
            translate([frame_x[0] - 1, -tail_win[0], dock_center_z - tail_win[1]]) cube([5, 2 * tail_win[0], 2 * tail_win[1]]);
            // M1.6 x 3 screw from the back through the carrier into each ear hole. The head sits in a
            // counterbore so it clears the columns when the arms bend in; the tip stops flush with the
            // ear plate front, so nothing drags in the groove.
            for (sy = [-1, 1]) translate([0, sy * pogo_hole_pitch / 2, dock_center_z]) rotate([0, 90, 0]) {
                translate([0, 0, frame_x[0] - 1]) cylinder(d = scr_clear, h = 5, $fn = 24);
                translate([0, 0, frame_x[0] - 1]) cylinder(d = scr_head, h = 1 + scr_cbore, $fn = 32);
            }
            for (sz = [-1, 1]) translate([frame_x[1] - 0.4, -car_y - 1, dock_center_z + sz * (pogo_flange_w / 2 + 0.05) - 0.25]) cube([1, 2 * car_y + 2, 0.5]);
        }
    }
}

// --- top frame: ties the two yoke sides together and carries the Hall sensor -------
// 2026-11-30. Sits on the four column pins, on top of both yoke shelves, under the base
// plate. The base plate presses it down (0.05 squeeze), so it also stops the yoke sides
// tipping. The Hall sensor lies flat in a seat directly under the base plate's Hall pocket,
// legs to +X, so it is fitted and wired with the sled outside the box. The bundle takes its
// old route: along +X under the base plate slot, then down between the +X spring arms.
// Prints upside down: the top face on the bed, no supports.
frm_top   = base_under + 0.05;
frm_rail  = [7.0, 13.0];                   // rail span in y, each side (the yoke shelves are 6.5..13)
frm_x     = frame_x[0] - 0.6;              // rail ends clear the spring arms
hall_xy   = [17.35, 0];                   // homing_mag_r in mech_layout.scad: the base plate pocket, under the cam magnet path
hall_body = [3.1, 4.1, 1.6];               // x (along the legs) , y, thickness
hall_fit  = 0.25;
hall_top  = base_under - 0.1;              // 40.9: 2.2 below the magnet face
seat_wall = 1.2;
seat_bot  = rail_z + rail_t - 1.8;         // 37.3: block under the seat
bundle_w  = 9.6;                           // MEASURED 9.0 heat-shrink bundle, starts at the body
module hall_seat_cut() {
    hx0 = hall_xy[0] - hall_body[0] / 2;
    translate([hx0 - hall_fit, -hall_body[1] / 2 - hall_fit, hall_top - hall_body[2]]) cube([hall_body[0] + 2 * hall_fit + 0.01, hall_body[1] + 2 * hall_fit, 5]);
    // legs and bundle leave +X from the body face
    translate([hx0 + hall_body[0] - 0.05, -bundle_w / 2, seat_bot - 1]) cube([10, bundle_w, 10]);   // from the body face: the seat walls stop short of it
}
module yoke_frame() difference() {
    union() {
        for (sy = [-1, 1]) translate([-frm_x, sy > 0 ? frm_rail[0] : -frm_rail[1], rail_z + rail_t]) cube([2 * frm_x, frm_rail[1] - frm_rail[0], frm_top - rail_z - rail_t]);
        // arm from the +Y rail to the seat, and the seat block
        hx0 = hall_xy[0] - hall_body[0] / 2 - hall_fit - seat_wall;
        hx1 = hall_xy[0] + hall_body[0] / 2 - 0.05;
        translate([hx0, -hall_body[1] / 2 - hall_fit - seat_wall, seat_bot]) cube([hx1 - hx0, frm_rail[0] + hall_body[1] / 2 + hall_fit + seat_wall + 0.01, frm_top - seat_bot]);
        translate([hx0, -frm_rail[0] - 0.01, rail_z + rail_t]) cube([hx1 - hx0, frm_rail[0] - hall_body[1] / 2 - hall_fit - seat_wall + 0.02, frm_top - rail_z - rail_t]);
    }
    hall_seat_cut();
    for (sx = [-1, 1], sy = [-1, 1]) translate([sx * col_xy[0], sy * col_xy[1], rail_z - 1]) cylinder(d = col_hole, h = 10, $fn = 32);
    // flat underside lead-in round each pin hole
    for (sx = [-1, 1], sy = [-1, 1]) translate([sx * col_xy[0], sy * col_xy[1], rail_z + rail_t - 0.01]) cylinder(d1 = col_hole + 1.0, d2 = col_hole, h = 0.5, $fn = 32);
}
module hall_in_frame() translate([hall_xy[0] - hall_body[0] / 2, -hall_body[1] / 2, hall_top - hall_body[2]]) cube(hall_body);
module print_frame_v2() translate([0, 0, frm_top]) rotate([180, 0, 0]) yoke_frame();

yoke_seat_bend  = frame_x[1] - pad_x[1];                         // 1.1: the carrier rests on the wall face round the pocket
yoke_slide_bend = yoke_seat_bend + pogo_flange_t + pogo_boss_t - pogo_pocket_d;   // 3.0: boss face back to the groove floor

module pogo_yoke_v2(bend = yoke_seat_bend) for (sx = [-1, 1]) mirror([sx < 0 ? 1 : 0, 0, 0]) yoke_side(bend);

module print_sled_v2() translate([0, 0, -box_floor]) electronics_sled_v2();
// both side pieces, outer face down, 30 mm apart
module print_yoke_v2(n = 2) for (i = [0:n - 1]) translate([0, i * 32, frame_x[1]]) rotate([0, 90, 0]) yoke_side();

// --- what goes on it, for checks and renders --------------------------------
module motor_v2() rotate([0, 0, 90]) motor_env(mot_seat + 0.1, motor_can_h, motor_boss_h, motor_wire_block_w);
module uln_v2()   translate([0, uln_y + drv_x, uln_z0 - seat_z]) rotate([0, 0, -90]) driver_env();
// mcp_env stands in the XZ plane facing -Y; lay it flat, parts up, under the can
module mcp_v2() translate([0, can_c[1] - mcp[1] / 2 - seat_z, mcp_z0 + mcp_y + pcb_t / 2])
                    rotate([-90, 0, 0]) mcp_env();
// the 5-pin connector: ear plate, boss, pin tails
module pogo_seated(sx) mirror([sx < 0 ? 1 : 0, 0, 0]) translate([0, 0, dock_center_z]) {
    translate([pad_x[1], -pogo_flange_l / 2, -pogo_flange_w / 2]) cube([pogo_flange_t, pogo_flange_l, pogo_flange_w]);
    translate([pad_x[1] + pogo_flange_t, -pogo_boss_l / 2, -pogo_boss_w / 2]) cube([pogo_boss_t, pogo_boss_l, pogo_boss_w]);
    translate([pad_x[1] - 4, -5.5, -0.5]) cube([4, 11, 1]);
}

assert(rail_z + rail_t < hall_keep_z, "yoke shelf reaches the base plate zone");
assert(col_xy[0] + col_w / 2 < frame_x[0] - yoke_slide_bend - 0.5, "spring arm hits a column when bent in");
assert(lock_x[1] + lock_top - (rail_z + pin_h) < col_xy[0] - col_pin / 2 - 0.1, "lock wedge sits on the column pin top");
assert(tail_win[0] < pogo_boss_l / 2, "the magnet boss would fit the tail window and go in backwards");
assert(2 * car_y < groove_w_box - 0.4, "carrier wider than the box groove");
assert(1.5 * (frame_x[1] - frame_x[0]) * yoke_slide_bend / pow(rail_z - car_z[1], 2) < 0.03, "spring arm strain over 3 % in the groove");
assert(uln_z0 + uln[1] < hall_keep_z, "ULN2003 reaches the Hall retainer");
assert(mcp_z0 + pcb_t + 5.54 < mot_seat, "MCP parts touch the motor can");
assert(mcp_z0 - st > 0.4, "MCP pads too thin");
assert(rail_z + pin_h < base_under - 0.5, "yoke pins reach the base plate");
assert(pin_h > base_under - rail_z - rail_t, "yoke can lift off its pins");
assert(abs(mot_seat + 0.1 + motor_can_h + motor_boss_h - cam_hub_z) < 0.11, "motor ring top is not at the cam hub");

part = "sled";   // -D part="yoke" for the other print, -D yoke_n=1 for one side
yoke_n = 2;
if (is_undef(no_print)) { if (part == "sled") print_sled_v2(); else if (part == "frame") print_frame_v2(); else print_yoke_v2(yoke_n); }
