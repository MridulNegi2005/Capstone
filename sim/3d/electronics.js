// =====================================================================
// Braillix — brain pod and electronics, built procedurally.
//
// Why procedural and not sourced CAD: every dimension below is traceable to
// cad/scad/esp32_pod_params.scad or docs/ELECTRONICS_BOM.md. A downloaded
// GrabCAD model looks nicer and tells you nothing about YOUR part — and most
// of them cannot be redistributed from a public repo anyway. A TO-92 is three
// cylinders; paying a licence headache for that is a bad trade.
//
// Coordinates match the CAD: Z up, millimetres, cell centred on the origin.
// =====================================================================
import * as THREE from 'three';

// ---- dimensions, all from the CAD ------------------------------------
// v8.5 (2026-08-26) dropped the whole tower 14mm: the motor now stands on a cup in
// the box floor and the mid-plate is gone. Every z in this file moved with it.
// hardware/scad/esp32_pod_params.scad. The pod is as tall as the cell now (58).
// The DevKit has no header strips: it sits on four corner supports with its
// underside at 28 and its own pins pointing down into Dupont plugs.
export const POD = {
  length: 68, width: 68, height: 58,
  wall: 4, floor: 3,
  devkit: { l: 51.8, w: 28.5, t: 1.6, xOffset: -1 },
  hdr: { pitch: 25.6 },                                // pin-row centres, MEASURED
  boardUnderZ: 28,
  dupont: { spacer: 2.5, h: 14 },                      // pin spacer, then the plug housing
  usb: { w: 14, h: 12, z: 14 },
  jack: { dia: 11.5, x: -20, y: 20 },                  // through the lid
  nav: { xs: [-14, 0, 14], z: 58 * 0.42, legY: -19.3 },
  pogo: { z: 15.5 },                                   // dock_interface.scad dock_center_z
  mag: { dia: 8.4, ys: [-18.5, 18.5], z: 13.5 },       // dock_mag_y / dock_mag_z
};
const CELL = { length: 68, width: 68, height: 58 };    // outer_box shell_height, tall box

// 28BYJ-48, 5V geared stepper. The shaft is OFFSET from the body centre by 8mm —
// this is the single most commonly wrong detail in models of this motor.
// All MEASURED, from cad/scad/motor_spec.scad — which now owns every motor number.
export const MOTOR = {
  dia: 28.1, height: 19.0, xOffset: -7.5,
  shaftDia: 5.0, shaftLen: 9.5, earSpan: 34.7, earW: 7.0, earT: 1.0,
  bossDia: 9.0, bossH: 3.25,   // raised ring at the shaft base; the hub stops on it
  // v2 sled (hardware/scad/v2/electronics_sled_v2.scad): the can sits in a cup
  // at 14.1 and its 3.25 ring meets the cam hub at 36.5. The motor is turned 90
  // degrees, so the body centre and the wire block are on -Y.
  seatZ: 14.1,
  faceZ: 33.25,
  cy: -7.5,
};

// Bought boards on the v2 sled (electronics_sled_v2.scad).
// ULN2003 module, 35 x 32 MEASURED: stands in the plane y = 21.5 near the back
// (+Y) wall, chip side toward the motor (-Y).
const HALL = { x: 17.35, z: 40.9 - 1.55 };
export const DRIVER = {
  pcbL: 35, pcbH: 32, pcbT: 1.6,
  y: 21.5, seatZ: 6.6,
  front: 8.5,          // chip, LEDs, JST socket
  back: 2.0,           // solder joints
};
// 7Semi MCP23017 breakout (BO-10180), 31 x 20: lies flat under the motor, parts
// up, centred under the can.
export const EXPANDER = {
  pcbL: 31, pcbH: 20, pcbT: 1.6,
  y: -7.5, z: 6.2,     // board underside
  front: 5.54,
  back: 2.0,
};

// ---- shared materials -------------------------------------------------
const M = {};
function mats() {
  if (M.pcbBlue) return M;
  const pbr = (color, metalness, roughness, extra = {}) =>
    new THREE.MeshStandardMaterial({ color, metalness, roughness, ...extra });
  const mask = (color) => new THREE.MeshPhysicalMaterial({ color, metalness: 0.05,
    roughness: 0.42, clearcoat: 0.35, clearcoatRoughness: 0.3 });
  M.pcbBlue   = mask(0x1b4b8f);
  M.pcbFr4    = pbr(0x9c8862, 0.05, 0.72);   // bare perfboard, no soldermask
  M.pcbBlack  = mask(0x16181e);
  M.shellPETG = pbr(0x5a6b7c, 0.05, 0.75, { transparent: true, opacity: 1 });
  M.tin       = pbr(0xc8ccd2, 0.60, 0.46);
  M.gold      = pbr(0xd6b45a, 0.62, 0.42);
  M.blackPlas = pbr(0x1a1a1e, 0.05, 0.60);
  M.whitePlas = pbr(0xe8e8ea, 0.05, 0.55);
  M.bluePlas  = pbr(0x2f6fd0, 0.05, 0.50);
  M.copper    = pbr(0xb5651d, 0.80, 0.35);
  M.ledRed    = pbr(0xff3b3b, 0.10, 0.35, { emissive: 0x330000 });
  M.ledGreen  = pbr(0x3bff7a, 0.10, 0.35, { emissive: 0x003311 });
  M.motorCan  = pbr(0x9ba3aa, 0.55, 0.50);
  M.resistor  = pbr(0x2b2b30, 0.10, 0.45);   // SMD chip resistor, black body
  M.resistTHT = pbr(0xd8c89a, 0.05, 0.55);   // through-hole, beige
  M.capCer    = pbr(0xc9a06a, 0.05, 0.60);   // ceramic, tan
  M.capElec   = pbr(0x23252c, 0.25, 0.55);   // electrolytic can
  // Metalness near 1 with low roughness makes a part a MIRROR. On specks this
  // size the only thing they can mirror is the three environment panels, so a
  // slow orbit dragged a bright streak across every pad and can — it read as
  // something spinning under the motor. Rougher and less metallic kills it.
  M.solder    = pbr(0xb9bcc2, 0.55, 0.52);
  M.crystal   = pbr(0xd9dde3, 0.60, 0.44);
  M.magnet    = pbr(0xe6e9ec, 0.45, 0.3);    // nickel: half metal, so a side face does not mirror the dark floor
  M.wire = {
    red:    pbr(0xd93b3b, 0.02, 0.42), black: pbr(0x1b1c20, 0.02, 0.45),
    yellow: pbr(0xe0bf34, 0.02, 0.42), green: pbr(0x3aa757, 0.02, 0.42),
    blue:   pbr(0x3a72c4, 0.02, 0.42), white: pbr(0xdfe2e6, 0.02, 0.42),
    orange: pbr(0xe07b2c, 0.02, 0.42), purple: pbr(0x8a54c4, 0.02, 0.42),
  };
  // The scene supplies a PMREM environment, so metals have something to reflect.
  // Without bumping this the tiny parts read as flat grey chips.
  // Was 0.42 here against 1.5 in app.js — a 3.5x mismatch that made the
  // mechanism and the electronics look photographed in different rooms.
  // One value now; wires stay lower because silicone really is matte.
  Object.values(M).forEach(m => { if (m.isMaterial) m.envMapIntensity = 1.0; });
  Object.values(M.wire).forEach(m => { m.envMapIntensity = 0.7; });
  return M;
}

// ---- tiny helpers -----------------------------------------------------
const box = (w, d, h, m, pos, name) => {
  const o = new THREE.Mesh(new THREE.BoxGeometry(w, d, h), m);
  o.position.set(...pos); if (name) o.name = name;
  // parts this small add nothing to the shadow and only feed acne
  o.castShadow = Math.max(w, d, h) > 3; o.receiveShadow = true;
  return o;
};
const cyl = (dia, h, m, pos, name, seg = 24, rotX = 0) => {
  const o = new THREE.Mesh(new THREE.CylinderGeometry(dia / 2, dia / 2, h, seg), m);
  o.rotation.x = rotX || Math.PI / 2;          // default: cylinder axis -> Z
  o.position.set(...pos); if (name) o.name = name;
  o.castShadow = Math.max(dia, h) > 3; o.receiveShadow = true;
  return o;
};

// A hollow shell drawn as five thin slabs. Cheaper and cleaner than CSG, and it
// lets the walls go transparent in X-ray while the electronics stay solid.
function hollowShell(L, W, H, wall, floor, mat, skipPlusX) {
  const g = new THREE.Group();
  g.add(box(L, W, floor, mat, [0, 0, floor / 2]));                       // floor
  g.add(box(wall, W, H - floor, mat, [-L / 2 + wall / 2, 0, floor + (H - floor) / 2]));
  if (!skipPlusX)
    g.add(box(wall, W, H - floor, mat, [L / 2 - wall / 2, 0, floor + (H - floor) / 2]));
  g.add(box(L - 2 * wall, wall, H - floor, mat, [0, -W / 2 + wall / 2, floor + (H - floor) / 2]));
  g.add(box(L - 2 * wall, wall, H - floor, mat, [0, W / 2 - wall / 2, floor + (H - floor) / 2]));
  return g;
}

// ---- discrete components ---------------------------------------------
// Real package sizes. 0805 is 2.0x1.25x0.5mm, SOT-23 is 2.9x1.3x1.1, and a DIP-16
// on 7.62mm rows is 19.7 long. At this scale they are specks, but a board with no
// specks on it reads as a toy.
const smd0805 = (m, pos, mat) => {
  const g = new THREE.Group();
  g.add(box(2.0, 1.25, 0.5, mat, [0, 0, 0.25]));
  for (const s of [-1, 1]) g.add(box(0.4, 1.31, 0.54, m.solder, [s * 0.8, 0, 0.27]));   // wider than the body: equal sides z-fight
  g.position.set(...pos);
  return g;
};
const dip = (m, pins, pos, name) => {
  const g = new THREE.Group();
  const L = pins / 2 * 2.54, W = 7.0;
  g.add(box(L, W, 3.4, m.blackPlas, [0, 0, 1.7]));
  g.add(cyl(2.2, 0.4, m.pcbBlue, [-L / 2 + 2, 0, 3.4], null, 12));    // pin-1 dimple
  for (let i = 0; i < pins / 2; i++)
    for (const s of [-1, 1])
      g.add(box(0.5, 0.9, 3.2, m.solder,
        [-L / 2 + 1.27 + i * 2.54, s * (W / 2 + 0.3), -1.0]));
  g.position.set(...pos); if (name) g.name = name;
  return g;
};
const electrolytic = (m, dia, h, pos) => {
  const g = new THREE.Group();
  g.add(cyl(dia, h, m.capElec, [0, 0, h / 2], null, 16));
  g.add(cyl(dia * 0.85, 0.3, m.solder, [0, 0, h - 0.1], null, 16));   // 0.05 proud of the can top
  g.position.set(...pos);
  return g;
};

// ---------------------------------------------------------------- ESP32
function esp32Devkit() {
  const m = mats(), g = new THREE.Group();
  const { l, w, t } = POD.devkit;
  g.add(box(l, w, t, m.pcbBlack, [0, 0, 0], 'pcb'));
  // WROOM-32 module: the metal can, offset to one end like the real board
  g.add(box(18, 25.5, 3.1, m.tin, [-l / 2 + 12, 0, t / 2 + 1.55], 'wroom'));
  g.add(box(6, 18, 0.6, m.pcbBlack, [-l / 2 + 24, 0, t / 2 + 0.3]));      // antenna keepout
  // USB-C socket at the -X end
  g.add(box(7.5, 9, 3.2, m.tin, [-l / 2 - 0.5, 0, t / 2 + 1.6], 'usb'));
  // two 15-pin male header rows
  for (const s of [-1, 1]) {
    g.add(box(38, 2.5, 2.5, m.blackPlas, [2, s * POD.hdr.pitch / 2, -t / 2 - 1.25]));
    for (let i = 0; i < 15; i++)
      g.add(box(0.6, 0.6, 6, m.gold, [2 - 17.8 + i * 2.54, s * POD.hdr.pitch / 2, -t / 2 - 3.6]));
  }
  const top = t / 2;
  // AMS1117-3.3 regulator in SOT-223 — the big tab is how you spot it
  g.add(box(6.5, 3.5, 1.6, m.blackPlas, [l / 2 - 15, 9.5, top + 0.8], 'ams1117'));
  g.add(box(3.2, 2.0, 0.3, m.solder, [l / 2 - 15, 11.6, top + 0.15]));
  // CH340C USB-serial, SOP-16
  g.add(box(10.0, 4.0, 1.5, m.blackPlas, [l / 2 - 27, -9.5, top + 0.75], 'ch340'));
  // BOOT and EN tactile buttons
  for (const [x, lbl] of [[l / 2 - 5, 'btn_en'], [l / 2 - 13, 'btn_boot']]) {
    g.add(box(6, 6, 2.5, m.blackPlas, [x, -10.5, top + 1.25], lbl));
    g.add(cyl(3.4, 1.0, m.whitePlas, [x, -10.5, top + 3.0], null, 12));
  }
  // power + user LEDs
  g.add(smd0805(m, [l / 2 - 21, -3.5, top], m.ledRed));
  g.add(smd0805(m, [l / 2 - 21, -0.5, top], m.ledGreen));
  // electrolytic bulk cap, and the crystal for the USB bridge
  g.add(electrolytic(m, 5.0, 5.5, [l / 2 - 8, 9.5, top]));
  g.add(box(3.2, 2.5, 0.9, m.crystal, [l / 2 - 27, -4.0, top + 0.45], 'xtal'));
  // decoupling caps and resistors scattered where the real board carries them
  const bits = [
    [-6, 5.5, 'r'], [-6, 8.0, 'r'], [-1, 10.5, 'c'], [4, 10.5, 'c'],
    [9, 5.0, 'r'], [14, 9.0, 'c'], [-11, -6.0, 'r'], [-2, -6.5, 'c'],
    [6, -10.5, 'r'], [12, -6.0, 'c'], [18, 4.0, 'r'], [-14, 9.5, 'c'],
  ];
  for (const [x, y, kind] of bits)
    g.add(smd0805(m, [x, y, top], kind === 'r' ? m.resistor : m.capCer));
  return g;
}

// ------------------------------------------------------------ ULN2003
// v8.8: the 35 x 32mm breakout is GONE. It never fitted — flat it wants 32mm of
// width against 12.35mm of clear strip, on edge it wants 32mm of height against
// 23mm. Almost all of that was the JST socket, the LED row and the header, none
// of which the cell uses. What remains is the part that does the work: a bare
// ULN2003AN in a DIP-16 socket on a cut scrap of perfboard.
// Every number here is from cad/scad/electronics_spec.scad.
function uln2003() {
  const m = mats(), g = new THREE.Group();
  const { pcbL, pcbH, pcbT } = DRIVER;
  const top = pcbT / 2;
  // Drawn flat in its own frame: 35 along x, 32 along y, parts up +z. The caller
  // stands it in the tall box. Layout follows driver_env(): the motor JST at the
  // top middle, the input headers low on the edge nearest the expander, and the
  // bottom 3mm left bare for the sled grooves.
  g.add(box(pcbL, pcbH, pcbT, m.pcbBlue, [0, 0, 0], 'pcb'));

  g.add(dip(m, 16, [-3, -1, top], 'uln_ic'));            // the ULN2003 itself, DIP-16

  // white 5-pin JST the motor plugs into, with the mated plug and its cable
  g.add(box(12, 9, 8, m.whitePlas, [0, 9.5, top + 4], 'motor_socket'));
  g.add(box(10, 7, 6, m.whitePlas, [0, 9.5, top + 11], 'motor_plug'));

  // IN1..IN4 and the 5V / GND pair, on the edge that faces the expander
  for (let i = 0; i < 4; i++)
    g.add(box(0.64, 0.64, 9, m.gold, [-15.5, -9 + i * 2.54, top + 4.5]));
  g.add(box(2.5, 10.5, 2.5, m.blackPlas, [-15.5, -5.2, top + 1.25]));
  for (let i = 0; i < 2; i++)
    g.add(box(0.64, 0.64, 9, m.gold, [-15.5, 4.7 + i * 2.54, top + 4.5]));
  g.add(box(2.5, 5.4, 2.5, m.blackPlas, [-15.5, 6, top + 1.25]));

  // the four coil LEDs - these are what let you SEE the step sequence
  for (let i = 0; i < 4; i++) {
    const led = smd0805(m, [2 + i * 3.5, -8, top], m.ledRed);
    led.name = 'coil_led_' + (i + 1);
    g.add(led);
    g.add(smd0805(m, [2 + i * 3.5, -10.5, top], m.resistor));
  }
  g.add(box(5, 2.5, 2.5, m.bluePlas, [13, 4, top + 1.25], 'jumper'));
  g.add(electrolytic(m, 4.0, 4.5, [13, -2, top]));
  return g;
}

// ------------------------------------------------------- MCP23017 board
function mcp23017() {
  const m = mats(), g = new THREE.Group();
  const { pcbL, pcbH, pcbT } = EXPANDER;
  const top = pcbT / 2;
  g.add(box(pcbL, pcbH, pcbT, m.pcbBlue, [0, 0, 0], 'pcb'));
  g.add(box(18, 7.5, 2.4, m.blackPlas, [0, 1, top + 1.2], 'mcp_ic'));   // SOIC-28
  // two 1 x 8 header rows along the long edges
  for (const sy of [-1, 1])
    for (let i = 0; i < 8; i++)
      g.add(box(0.64, 0.64, 2.5, m.gold, [-8.9 + i * 2.54, sy * 7.5, top + 1.25]));
  g.add(box(6, 5, 5.54, m.whitePlas, [12, 1, top + 2.77], 'qwiic'));    // the JST
  return g;
}

// ---------------------------------------------------- 28BYJ-48 stepper
// Replaces the plain cylinder baked into the GLB. The offset shaft, the gearbox
// bulge and the connector are what make it recognisable as this exact motor.
function stepper28byj() {
  const m = mats(), g = new THREE.Group();
  const { dia, height, xOffset, shaftDia, shaftLen, earSpan, earW, earT,
          bossDia, bossH } = MOTOR;
  g.add(cyl(dia, height, m.motorCan, [0, 0, height / 2], 'motor_can', 32));
  g.add(cyl(dia - 1.5, 0.8, m.motorCan, [0, 0, height - 0.4], null, 32));   // crimped lid
  // The shaft boss, then the shaft. shaftLen is measured face-to-tip, so the
  // 5mm cylinder only covers what is left above the boss.
  g.add(cyl(bossDia, bossH, m.motorCan, [-xOffset, 0, height + bossH / 2], null, 20));
  const stub = shaftLen - bossH;
  g.add(cyl(shaftDia, stub, m.tin, [-xOffset, 0, height + bossH + stub / 2], 'shaft', 16));
  // mounting ears
  for (const s of [-1, 1])
    g.add(box(earW, earT, earW, m.tin, [s * earSpan / 2 - 0, 0, height - earW / 2]));
  // the blue 5-pin connector, and a hint of the wire bundle
  g.add(box(6, 14.5, 8, m.bluePlas, [dia / 2 - 1, 0, height / 2], 'connector'));
  g.add(cyl(3.4, 12, m.blackPlas, [dia / 2 + 6, 0, height / 2], 'harness', 12, 0));
  return g;
}

// --------------------------------------------------------- A3144 hall
// base_plate.scad:98-106 — the pocket is 4.1 wide x 3.1 deep x 1.6 HIGH, buried in
// the plate with 0.4mm of material left between it and the cam pocket floor. It was
// previously drawn 3.1mm tall standing up at z=45, which put it inside the cam disc.
function hallSensor() {
  const m = mats(), g = new THREE.Group();
  g.add(box(4.1, 3.1, 1.6, m.blackPlas, [0, 0, 0], 'to92'));
  for (let i = -1; i <= 1; i++)
    g.add(box(0.45, 0.45, 5, m.tin, [i * 1.27, 0, -3.3]));   // legs hang below
  return g;
}

// ---------------------------------------------------------- barrel jack
function barrelJack() {
  const m = mats(), g = new THREE.Group();
  g.add(cyl(11.5, 3, m.blackPlas, [0, 0, 1.5], 'flange', 20));
  g.add(cyl(8.0, 11, m.blackPlas, [0, 0, -5.5], 'body', 20));
  g.add(cyl(7.4, 6.5, m.blackPlas, [0, 0, 6.25], 'barrel', 20));
  // the centre pin lives INSIDE the barrel; it used to spear 6mm out past the rim
  // and read as a second motor shaft sticking out of the lid
  g.add(cyl(2.1, 5.0, m.tin, [0, 0, 5.5], 'pin', 12));
  return g;
}

// ---------------------------------------------- the pogo connector, a real part
// 5P magnetic spring-loaded pogo connector, male/female pair. Every number is
// from cad/scad/dock_interface.scad, which took them off the manufacturer
// drawing -- this replaced four loose pins floating on a guessed 10 x 8mm
// "receiver envelope" that predated owning the part and was wrong in both axes.
//
// The connector is a top hat mounted FROM THE INSIDE: a 27mm ear plate carrying
// the two mounting holes, with a 20mm boss standing 2mm proud of it. The boss
// pushes out through the wall and the ear plate stays behind it, flat against
// the inner face -- so undocking pulls the plate INTO the wall and the wall
// takes the load, not the two M1.6 screws.
export const POGO = {
  holePitch: 23.0, pinPitch: 2.54, pins: 5, magPitch: 16.0,
  bossL: 20.0, bossW: 4.0, bossT: 2.0,
  flangeL: 27.0, flangeW: 4.0, flangeT: 2.0,
  pocketD: 2.1, wall: 4.0,
  faceX: 4.1,                 // where the boss face lands: 0.1mm proud of 4.0
  pinHeadDia: 0.9, pinTailDia: 0.7, travel: 1.0,
};

// Local frame: x = 0 is the wall's OUTER face and +X is the mating direction,
// so every number below reads the way dock_interface.scad describes it.
function pogoConnector(male = true) {
  const m = mats(), g = new THREE.Group();
  const P = POGO;
  const bossX0 = P.faceX - P.wall - P.bossT;       // -1.9
  const flangeX0 = bossX0 - P.flangeT;             // -3.9

  const slab = (l, w, t, x, name) =>
    box(t, l, w, m.blackPlas, [x + t / 2, 0, 0], name);

  g.add(slab(P.flangeL, P.flangeW, P.flangeT, flangeX0, 'pogo_flange'));
  g.add(slab(P.bossL, P.bossW, P.bossT, bossX0, 'pogo_boss'));

  // the connector's OWN magnets, the two discs visible in the product photo.
  // Small -- they align the last millimetre; the 8mm shell magnets do the
  // holding. dock_interface.scad keeps both for exactly that reason.
  // AXIS ALONG X. cyl() already sets rotation.x = PI/2 to stand its axis up on
  // Z, so rotation.set() here REPLACES that -- and rotating a CylinderGeometry
  // about Y leaves its axis on Y, where it started. Every disc in this function
  // then lay along the connector's length instead of through it, and a 3mm
  // magnet in a 2mm boss stood 1.2mm proud of the face. Rotate about Z.
  for (const sy of [-1, 1]) {
    // front face 0.05 proud of the boss: a face exactly ON the boss face
    // z-fights, which drew a flickering sunburst over the disc
    const d = cyl(3.0, 0.6, m.magnet,
      [P.faceX - P.wall - 0.25, sy * P.magPitch / 2, 0], null, 20);
    d.rotation.set(0, 0, Math.PI / 2);
    g.add(d);
  }

  // 5 contacts on 2.54. A male carries sprung plungers; a female is a flat
  // target ring, which is the whole point -- flat-to-sprung has no alignment
  // tolerance problem and nothing to snap off.
  const span = (P.pins - 1) * P.pinPitch;
  for (let i = 0; i < P.pins; i++) {
    const y = -span / 2 + i * P.pinPitch;
    const barrel = cyl(1.4, P.bossT - 0.1, m.tin, [bossX0 + P.bossT / 2, y, 0], null, 12);
    barrel.rotation.set(0, 0, Math.PI / 2);
    g.add(barrel);
    if (male) {
      const pl = cyl(P.pinHeadDia, P.travel + 0.6,
        m.gold, [P.faceX - P.wall + 0.3, y, 0], null, 12);
      pl.rotation.set(0, 0, Math.PI / 2);
      g.add(pl);
      const tip = new THREE.Mesh(new THREE.SphereGeometry(P.pinHeadDia / 2, 10, 8), m.gold);
      tip.position.set(P.faceX - P.wall + 0.6, y, 0);
      g.add(tip);
    } else {
      const ring = cyl(1.8, 0.25, m.gold, [P.faceX - P.wall - 0.05, y, 0], null, 14);
      ring.rotation.set(0, 0, Math.PI / 2);
      g.add(ring);
    }
    // solder tails, out the back of the ear plate
    const tail = cyl(P.pinTailDia, 1.5, m.solder, [flangeX0 - 0.75, y, 0], null, 8);
    tail.rotation.set(0, 0, Math.PI / 2);
    g.add(tail);
  }

  // M1.6 retention screws, y = +/-11.5
  for (const sy of [-1, 1]) {
    const h = cyl(2.4, 0.8, m.tin, [flangeX0 - 0.4, sy * P.holePitch / 2, 0], null, 12);
    h.rotation.set(0, 0, Math.PI / 2);
    g.add(h);
  }
  return g;
}

// ---------------------------------------------------------------- wires
// THE MOTOR IS A SOLID. Wires used to be routed by eye, and three of the five
// pogo runs had a control point literally inside the can - the loom went
// straight through the motor. Hand-placing waypoints around a 28mm cylinder is
// the wrong tool; the can is a known shape, so the routing should be made to
// respect it and stay respecting it when anything moves.
//
// Keep-out is the can plus half the wire plus air. Ears and the wire block sit
// outside this and are small enough that the clearance covers them.
const CAN_CLEAR = 1.9;
const canKeepOut = () => ({
  cx: 0, cy: MOTOR.cy,
  r: MOTOR.dia / 2 + CAN_CLEAR,
  z0: MOTOR.seatZ - 0.4,
  z1: MOTOR.faceZ + 0.4,
});

const wrapPi = a => Math.atan2(Math.sin(a), Math.cos(a));

// The driver assembly is the other thing in the bay a wire can end up inside.
// It is a slab, not a cylinder, so it gets its own keep-out: an AABB in world
// space, grown by half a wire. Points inside are pushed out through the nearest
// face, which for this geometry is always -X -- the side the pads are on and
// the side every run approaches from.
// Solid boxes the loom must stay out of, in world space and grown by half a
// wire. Each board's solid spans its solder side to its parts side; the motor's
// wire block hangs off the -X side of the can.
const keepOuts = () => {
  const d = DRIVER, e = EXPANDER, g = 0.6;
  return [
    { x0: -d.pcbL / 2 - g, x1: d.pcbL / 2 + g,
      y0: d.y - d.pcbT / 2 - d.front - g, y1: d.y + d.pcbT / 2 + d.back + g,
      z0: d.seatZ - g, z1: d.seatZ + d.pcbH + g },
    { x0: -e.pcbL / 2 + 1.5, x1: e.pcbL / 2 - 1.5,
      y0: e.y - e.pcbH / 2 - g, y1: e.y + e.pcbH / 2 + g,
      z0: e.z - e.back - g, z1: e.z + e.pcbT + e.front + g },
    { x0: -8 - g, x1: 8 + g, y0: -25.5 - g, y1: -20 + g,
      z0: MOTOR.seatZ - g, z1: MOTOR.seatZ + 8 + g },
  ];
};

function avoidBoxes(pts) {
  const last = pts.length - 1;
  return pts.map((pt, i) => {
    // a wire is allowed to touch what it lands ON; only the run between the
    // ends has to keep clear
    if (i === 0 || i === last) return pt;
    for (const b of keepOuts()) {
      const [x, y, z] = pt;
      if (!(x > b.x0 && x < b.x1 && y > b.y0 && y < b.y1 && z > b.z0 && z < b.z1)) continue;
      // nearest face wins, so a point that has only just crept in does not get
      // flung across the bay
      pt = [
        [x - b.x0, [b.x0, y, z]], [b.x1 - x, [b.x1, y, z]],
        [y - b.y0, [x, b.y0, z]], [b.y1 - y, [x, b.y1, z]],
        [z - b.z0, [x, y, b.z0]], [b.z1 - z, [x, y, b.z1]],
      ].sort((p, q) => p[0] - q[0])[0][1];
    }
    return pt;
  });
}

// Two passes, because fixing the control points is not enough on its own: a
// spline through two points either side of the can still cuts the chord.
//   1. shove any point that is inside the cylinder radially out to the surface
//   2. where the run BETWEEN two points still clips it, insert a waypoint on
//      the surface at the bisecting angle, so the wire takes the short way
//      round instead of through
function avoidMotor(pts) {
  const { cx, cy, r, z0, z1 } = canKeepOut();
  const band = z => z > z0 && z < z1;
  const push = ([x, y, z]) => {
    if (!band(z)) return [x, y, z];
    const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy);
    if (d >= r) return [x, y, z];
    if (d < 1e-6) return [cx + r, cy, z];         // dead on the axis
    const k = r / d;
    return [cx + dx * k, cy + dy * k, z];
  };

  const out = [];
  for (let i = 0; i < pts.length; i++) {
    const a = push(pts[i]);
    out.push(a);
    if (i === pts.length - 1) break;
    const b = push(pts[i + 1]);
    if (!band(a[2]) && !band(b[2])) continue;

    // closest approach of segment a->b to the can axis
    const ax = a[0] - cx, ay = a[1] - cy;
    const vx = (b[0] - cx) - ax, vy = (b[1] - cy) - ay;
    const L2 = vx * vx + vy * vy;
    if (L2 < 1e-9) continue;
    const t = Math.max(0, Math.min(1, -(ax * vx + ay * vy) / L2));
    if (Math.hypot(ax + vx * t, ay + vy * t) >= r) continue;

    // Walk the arc rather than dropping one point on the bisector. A
    // Catmull-Rom does not stay inside the hull of its control points, so a
    // single midpoint over a long sweep still let the curve dip back into the
    // can - measured 1.07mm of penetration. One point per ~30 degrees holds it
    // on the surface.
    const aa = Math.atan2(ay, ax);
    const sweep = wrapPi(Math.atan2(b[1] - cy, b[0] - cx) - aa);
    const n = Math.max(1, Math.ceil(Math.abs(sweep) / (Math.PI / 6)));
    for (let k = 1; k <= n; k++) {
      const f = k / (n + 1);
      const ang = aa + sweep * f;
      out.push([cx + Math.cos(ang) * r * 1.05,
                cy + Math.sin(ang) * r * 1.05,
                a[2] + (b[2] - a[2]) * f]);
    }
  }
  return out;
}

// Dupont jumpers drawn as swept tubes through a Catmull-Rom curve. Real jumpers
// sag and bulge; dead-straight lines look like a schematic, not a build.
function wire(pts, mat, dia = 0.9) {
  const route = avoidMotor(avoidBoxes(pts));
  const curve = new THREE.CatmullRomCurve3(route.map(p => new THREE.Vector3(...p)));
  // more segments than before: the arc waypoints put real curvature in these
  // runs, and 18 samples faceted it visibly
  const o = new THREE.Mesh(new THREE.TubeGeometry(curve, 40, dia / 2, 6, false), mat);
  o.castShadow = true;
  return o;
}
// NOTHING crosses the dock gap. That is the entire point of the pogo interface:
// four spring pins meet four flat pads and carry 5V, GND, SDA, SCL
// (docs/DEMO_VS_PRODUCT.md:130). Each cell drives its own motor locally, so the
// coil lines never leave the cell they belong to. An earlier version ran jumpers
// straight through the pod wall into the cell, which would have made the pogo
// pins decorative.
// Five ways, and the fifth is a SECOND GROUND, not a spare. Decided by the
// electronics fork and documented in docs/BUILD_PACK.md Part 10; the order is
// part of the decision, so do not re-sort this array.
//
//     pin 1    pin 2    pin 3    pin 4    pin 5
//     GND      SCL      5V       SDA      GND
//
// The brain sits at one end of the chain, so the joint nearest it returns the
// current of every cell downstream. Eight cells refreshing together is ~2.0A,
// which is a 2.54mm pogo contact at its rating dissipating 0.4W in one spring.
// Worse, ground is also the I2C reference: 200mV of offset puts the far cell's
// SDA low at 0.4V against an 0.825V V_IL budget, so half the noise margin is
// lost inside the connector. It only fails when several motors move at once,
// which is what makes it intermittent.
//
// Ground is the one doubled, not 5V: both carry the same current, but only
// ground also carries the signal reference.
const POGO_NET = ['GND', 'SCL', '5V', 'SDA', 'GND'];
const pogoY = i => -(POGO.pins - 1) * POGO.pinPitch / 2 + i * POGO.pinPitch;

// Where the per-cell I/O expander goes in the multi-cell product. It does not exist
// yet, and pretending otherwise is why several wires used to stop in mid-air: SDA,
// SCL and the four IN lines have nothing on a ULN2003 to land on. They terminate
// here instead, on a real footprint, which is the honest picture.
// Inside the pod: DevKit header -> the four pogo pins on the dock wall.
// Pin x on a DevKit row, pin 0 at the USB (-X) end.
const espPinX = i => POD.devkit.xOffset + 2 - 17.8 + i * 2.54;
const plugBottom = () => POD.boardUnderZ - POD.dupont.spacer - POD.dupont.h;

function podHarness() {
  const m = mats(), g = new THREE.Group(), W = m.wire;
  g.name = 'pod_wiring';
  // colour follows the NET, so both grounds are black and the doubling is
  // visible rather than something you have to read the array to notice
  const NETCOL = { GND: W.black, '5V': W.red, SDA: W.blue, SCL: W.yellow };
  const cols = POGO_NET.map(n => NETCOL[n]);
  const rowY = POD.hdr.pitch / 2;
  const zb = plugBottom();
  // the connector's solder tails sit behind the ear plate, inside the wall
  const pinX = POD.length / 2 - POGO.wall + 0.2;
  // +Y row -> the dock: the wires leave the plug bottoms and rise to the connector
  for (let i = 0; i < POGO.pins; i++) {
    const x0 = espPinX(10 + i);
    const o = (i - (POGO.pins - 1) / 2) * 1.1;
    g.add(wire([
      [x0, rowY, zb],
      [x0 + 2, rowY - 3, zb - 3],
      [21, 7 + o, 9],
      [pinX - 2, pogoY(i) * 1.2, POD.pogo.z - 1],
      [pinX, pogoY(i), POD.pogo.z],
    ], cols[i], 0.85));
  }
  // DC jack -> 5V and GND, down from the lid outside the board edge
  const jz = POD.height - POD.wall - 11;
  for (const [c, dx, i] of [[W.red, -1.5, 0], [W.black, 1.5, 1]])
    g.add(wire([
      [POD.jack.x + dx, POD.jack.y, jz],
      [POD.jack.x + dx - 2, POD.jack.y + 2, 34],
      [POD.jack.x + dx, rowY + 4, 18],
      [espPinX(i), rowY + 0.5, zb - 3],
      [espPinX(i), rowY, zb],
    ], c, 0.85));
  // nav switches -> the -Y row, one signal each plus a shared ground
  const { xs, z, legY } = POD.nav;
  xs.forEach((nx, k) => {
    for (const [c, sz, pin] of [[[W.green, W.orange, W.purple][k], 2.25, 2 + k * 2], [W.black, -2.25, 3 + k * 2]])
      g.add(wire([
        [nx + 3.25, legY, z + sz],
        [nx + 4, legY + 4, z + sz - 3],
        [espPinX(pin), -rowY - 4, zb - 3],
        [espPinX(pin), -rowY, zb],
      ], c, 0.75));
  });
  return g;
}

// Inside the cell: pogo pads -> driver, driver -> motor, hall -> the pocket.
// Every control point is kept inside the shell. There is no mid plate and no
// electronics bay any more, so every run is a hop across the open box floor.
function cellHarness() {
  const m = mats(), g = new THREE.Group(), W = m.wire;
  g.name = 'cell_wiring';
  const NETCOL = { GND: W.black, '5V': W.red, SDA: W.blue, SCL: W.yellow };
  const cols = POGO_NET.map(n => NETCOL[n]);
  const FACE = -CELL.length / 2;                        // -34, the dock face
  const d = DRIVER, e = EXPANDER;
  const dz = local => d.seatZ + d.pcbH / 2 + local;     // driver local y -> world z
  // The driver header pins are on its -X edge and point at the motor (-Y).
  const pinY = d.y - d.pcbT / 2 - 9.5;
  const drvIn = i => [-15.5, pinY, dz(-9 + i * 2.54)];
  const drvPwr = i => [-15.5, pinY, dz(4.7 + i * 2.54)];
  // The expander lies under the can. Its wires are soldered to pads on the two
  // short edges, which the side windows of the motor cup leave open.
  const exTop = e.z + e.pcbT + 0.3;
  const exL = i => [-e.pcbL / 2 + 1.2, e.y - 8 + i * 2.3, exTop];
  const exR = i => [e.pcbL / 2 - 1.2, e.y - 8 + i * 2.3, exTop];

  // dock -> driver power and dock -> expander bus, through the -X cup window
  let pwr = 0;
  for (let i = 0; i < POGO.pins; i++) {
    const y = pogoY(i);
    const power = POGO_NET[i] === 'GND' || POGO_NET[i] === '5V';
    const start = [FACE + POGO.wall - 0.2, y, POD.pogo.z];
    const run = power ? [
      start,
      [-26.5, y * 0.5 + 1, POD.pogo.z - 1],
      [-20, 5 + y * 0.3, dz(3)],
      [-17, pinY - 1.5, dz(4.7 + pwr * 2.54)],
      drvPwr(Math.min(pwr++, 1)),
    ] : [
      start,
      [-26.5, y * 0.5 - 2, POD.pogo.z - 2],
      [-20.5, e.y + y * 0.4, 9.5],
      exL(POGO_NET[i] === 'SDA' ? 0 : 1),
    ];
    g.add(wire(run, cols[i], 0.85));
  }

  // expander -> driver IN1..IN4, up the -X side to the header
  for (let i = 0; i < 4; i++)
    g.add(wire([
      exL(4 + i),
      [-19.5, e.y + 1 + i, 10],
      [-19.5, 7 + i * 0.6, dz(-9 + i * 2.54) - 1],
      [-17, pinY - 1.5, dz(-9 + i * 2.54)],
      drvIn(i),
    ], [W.green, W.orange, W.purple, W.white][i], 0.8));

  // motor -> driver. The lead leaves the wire block on the -Y side, goes round
  // the -X side of the can and plugs into the JST at the top of the driver.
  for (let i = 0; i < 5; i++) {
    const o = (i - 2) * 1.0;
    g.add(wire([
      [o * 1.4, -25.5, MOTOR.seatZ + 4],
      [-8 + o, -27, MOTOR.seatZ + 6],
      [-19.5 + o * 0.3, -9, 27],
      [-14 + o * 0.3, 10, 33],
      [o * 1.6, 9.2, dz(9.5)],
    ], [W.blue, W.purple, W.yellow, W.orange, W.red][i], 0.8));
  }

  // Hall legs -> the expander. The sensor sits in the yoke frame under the base
  // plate with its legs toward +X; the wires drop down the +X side.
  for (const [c, dy, i] of [[W.red, -1.27, 0], [W.black, 0, 1], [W.white, 1.27, 2]])
    g.add(wire([
      [HALL.x + 4.5, dy, HALL.z],
      [HALL.x + 6.5, dy - 1, HALL.z - 4],
      [21, -3 + dy, 24],
      [20, e.y + 2 + i, 10],
      exR(i + 2),
    ], c, 0.8));
  return g;
}

// ================================================== the assembled pod
// `printed` is the real shell+lid loaded from pod.glb, which OpenSCAD generated from
// esp32_pod_shell.scad. Passing it in beats redrawing the box here: the USB opening,
// pogo recess, antenna grille, magnet pockets and screw bosses are the features people
// actually want to look at, and slabs have none of them.
export function buildBrainPod(printed) {
  const m = mats(), pod = new THREE.Group();
  pod.name = 'brain_pod';
  const { length: L, width: W, height: H, wall, floor } = POD;

  if (printed) {
    pod.add(printed);
  } else {                                  // fallback if pod.glb is missing
    const shell = hollowShell(L, W, H, wall, floor, m.shellPETG.clone(), false);
    shell.name = 'pod_shell';
    pod.add(shell);
    const lid = box(L, W, wall, m.shellPETG.clone(), [0, 0, H - wall / 2]);
    lid.name = 'pod_lid';
    pod.add(lid);
  }

  // Dupont plugs on the pins that are wired: dock and jack on +Y, buttons on -Y
  const headers = new THREE.Group(); headers.name = 'pod_headers';
  const zc = plugBottom() + POD.dupont.h / 2;
  for (const [sy, pins] of [[1, [0, 1, 10, 11, 12, 13, 14]], [-1, [2, 3, 4, 5, 6, 7]]])
    for (const i of pins)
      headers.add(box(2.5, 2.5, POD.dupont.h, m.blackPlas, [espPinX(i), sy * POD.hdr.pitch / 2, zc]));
  pod.add(headers);

  const dk = esp32Devkit();
  dk.name = 'esp32';
  dk.position.set(POD.devkit.xOffset, 0, POD.boardUnderZ + POD.devkit.t / 2);
  pod.add(dk);

  const jack = barrelJack();
  jack.name = 'dc_jack';
  jack.position.set(POD.jack.x, POD.jack.y, H - wall);
  pod.add(jack);

  // The pod carries the MALE half on its +X face, which is the one that meets
  // the cell. Local x=0 of the connector is the wall's outer surface.
  const pins = pogoConnector(true);
  pins.name = 'pogo_pins';
  pins.position.set(L / 2, 0, POD.pogo.z);
  pod.add(pins);

  pod.add(podHarness());

  // Dock magnets. esp32_pod_shell.scad:52 cuts the pocket from the OUTER dock face
  // inward, so the disc sits FLUSH with x = +L/2 with its axis along X — not buried
  // mid-wall, and not lying on its side.
  const mags = new THREE.Group();
  mags.name = 'pod_magnets';
  for (const y of POD.mag.ys) {
    const mag = cyl(POD.mag.dia, 1.2, m.magnet, [L / 2 - 0.6, y, POD.mag.z], null, 20);
    mag.rotation.set(0, 0, Math.PI / 2);   // cylinder's Y axis -> X, facing the cell
    mags.add(mag);
  }
  pod.add(mags);
  return pod;
}

// ======================================== electronics inside the cell
// `realMotor` is motor.glb — the downloaded 28BYJ-48 with its five fake straight
// leads stripped and the output shaft landed on the origin. Falls back to the
// procedural can if it is missing.
export function buildCellElectronics(realMotor) {
  const m = mats(), root = new THREE.Group();
  root.name = 'cell_electronics';
  // The Electronics button hides only the innards. The dock connectors and
  // magnets sit in the walls and are always on show, as on the pod.
  const g = new THREE.Group(); g.name = 'cell_innards';
  const dock = new THREE.Group(); dock.name = 'cell_dock';
  root.add(g, dock);

  // Each board is drawn flat (long edge along x, short along y, parts +z) and
  // stood on its long edge here by naming where those three axes end up.
  const stand = (o, ax, ay, az) => o.quaternion.setFromRotationMatrix(
    new THREE.Matrix4().makeBasis(ax, ay, az));
  const X = new THREE.Vector3(1, 0, 0), Y = new THREE.Vector3(0, 1, 0),
        Z = new THREE.Vector3(0, 0, 1);

  const drv = uln2003();
  drv.name = 'uln2003';
  stand(drv, X, Z, Y.clone().negate());                 // parts face -Y, the motor
  drv.position.set(0, DRIVER.y, DRIVER.seatZ + DRIVER.pcbH / 2);
  g.add(drv);

  const mcp = mcp23017();
  mcp.name = 'mcp23017';                                // flat, parts up
  mcp.position.set(0, EXPANDER.y, EXPANDER.z + EXPANDER.pcbT / 2);
  g.add(mcp);

  const mot = realMotor || stepper28byj();
  mot.name = 'stepper';
  // Turned 90 degrees: the body offset and the wire block point -Y. The GLB
  // has its origin on the shaft; the procedural one on the body centre.
  mot.rotation.z = Math.PI / 2;
  mot.position.set(0, realMotor ? 0 : MOTOR.cy, MOTOR.faceZ - MOTOR.height);
  g.add(mot);

  // The A3144 lies in the seat of the yoke frame, under the cam magnet path,
  // legs toward +X.
  const hall = hallSensor();
  hall.name = 'hall';
  stand(hall, Y, Z.clone().negate(), X.clone().negate());
  hall.position.set(HALL.x, 0, HALL.z);
  g.add(hall);

  // outer_box.scad cuts dock_pogo_cutout on BOTH walls, so a cell is female on
  // -X (meeting the pod, or the cell before it) and male on +X (meeting the
  // cell after it). That is what makes the row chain in one direction.
  const pads = pogoConnector(false);
  pads.name = 'pogo_pads';
  pads.rotation.set(0, Math.PI, 0);          // mating direction -> -X
  pads.position.set(-CELL.length / 2, 0, POD.pogo.z);
  dock.add(pads);

  const outPins = pogoConnector(true);
  outPins.name = 'pogo_out';
  outPins.position.set(CELL.length / 2, 0, POD.pogo.z);
  dock.add(outPins);

  // mating magnets, flush with both dock faces, polarised to attract
  const cellMagnets = new THREE.Group(); cellMagnets.name = 'cell_magnets';
  for (const sx of [-1, 1])
    for (const y of POD.mag.ys) {
      const mag = cyl(POD.mag.dia, 1.2, m.magnet,
        [sx * (CELL.length / 2 - 0.6), y, POD.mag.z], null, 20);
      mag.rotation.set(0, 0, Math.PI / 2);
      cellMagnets.add(mag);
    }
  dock.add(cellMagnets);

  g.add(cellHarness());
  return root;
}

// ============================================ what each piece actually is
export const PART_INFO = [
  ['brain_pod', 'ESP32 BRAIN POD',
   'Holds the controller, the power inlet and three navigation buttons; one pod drives the whole chain. 68x68x58, the same size as a cell, so the row reads as one product. The dock connector and magnets sit at the same height as on the cells.'],
  ['esp32', 'ESP32-WROOM-32 DEVKIT',
   'The controller. 51.8x28.5mm, held at its ends by four snap hooks with its underside at 28mm. Its own pins point down into Dupont plugs, so it lifts out with no soldering. Runs the text-to-braille encoding and drives the motor.'],
  ['dc_jack', 'DC BARREL JACK 5.5/2.1',
   'Power in, through the lid. The flange sits flush in a recess at the lid top, level with the cell top plate. Polarity verified: centre positive.'],
  ['pogo_out', 'POGO CONNECTOR - MALE (+X)',
   'The half that meets the NEXT cell. Chaining is one-directional: female on -X, male on +X, so bricks only go together one way round. Five ways on 2.54mm pitch: GND, SCL, 5V, SDA, GND. Ground is doubled because the joint nearest the brain returns the current of every cell downstream, and ground is also the I2C reference.'],
  ['pogo_pins', 'POGO CONNECTOR - 5P MAGNETIC (MALE)',
   'A bought part: 23mm mounting pitch, 20mm boss, five ways on 2.54mm pitch (GND, SCL, 5V, SDA, GND - ground doubled), with two small magnets of its own for final alignment. It mounts from INSIDE - the ear plate bears on the inner wall face, so undocking pulls it into the wall rather than onto its two M1.6 screws. Only power and the I2C bus cross here, never the motor coils, which is why adding a cell needs no extra wiring at all.'],
  ['pod_switch_bar', 'SWITCH BAR (PETG)',
   'Holds the three tactile switches behind the navigation buttons. It slides down two rails in the shell, and a press pushes it back against the rails.'],
  ['nav_buttons', 'NAVIGATION BUTTONS (RESIN)',
   'Previous, select and next. Each button goes through the front wall with a flange inside, so it cannot fall out, and a flat stops it turning.'],
  ['pod_shell', 'POD SHELL (PETG)',
   'The real printed part, straight from esp32_pod_shell.scad - 4mm walls, the USB service opening, the pogo recess, the magnet pockets and the slotted grille that keeps the WiFi antenna out of solid plastic.'],
  ['stepper', '28BYJ-48 STEPPER  (model: NandouTech, CC-BY)',
   'The only moving actuator. 28mm can, 19mm tall, 4096 steps per turn. A cup on the sled grips the can, and its shaft ring meets the bottom of the cam hub. The output shaft is offset 7.5mm from the body centre, so the motor is turned to put the body and its wire block toward the front (-Y).'],
  ['mcp23017', 'MCP23017 I/O EXPANDER (7Semi BO-10180)',
   'Turns the two-wire I2C bus into the four coil lines and reads the Hall sensor, so every cell needs only power and I2C from the dock. 31x20mm, lying flat under the motor with its parts up, held on four pads and two hooks of the sled.'],
  ['uln2003', 'ULN2003 DRIVER MODULE',
   'Darlington array. The expander cannot supply the motor coils directly, so its four outputs switch this instead. The 35x32mm module stands against the back (+Y) wall, chip side toward the motor, on two sled bars with pegs and hooks. The four LEDs show the coil sequence as it steps.'],
  ['hall', 'HALL SENSOR (BARE TO-92)',
   'Finds home. On power-up the cam turns until its 3x1.5mm magnet passes the sensor - the only way the firmware learns which of the 64 positions it is sitting on. A bare A3144 held in a seat of the yoke frame, under the base plate.'],
  ['pogo_pads', 'POGO CONNECTOR - 5P MAGNETIC (FEMALE)',
   'The mating half on the -X face. Flat-to-sprung means no alignment tolerance problem and nothing to snap off. Its own magnets align the last millimetre; the 8mm shell magnets either side do the holding.'],
  ['pod_magnets', 'DOCK MAGNETS 8x1mm',
   'Two per face, flush with the dock wall at y +/-18.5, either side of the connector. Poles are reversed between pod and cell so they only latch the right way round - you physically cannot dock a cell backwards.'],
  ['cell_wiring', 'THE CELL WIRING',
   'Power and I2C from the dock, four coil lines from the expander to the driver, the five-core motor lead, and three wires from the Hall sensor. The runs go round the sides of the motor cup, clear of the can.'],
];
