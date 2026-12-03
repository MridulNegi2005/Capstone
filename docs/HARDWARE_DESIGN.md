# Braillix Hardware Design Record

This document records the hardware of Braillix: what it is, how it works, how the design changed and why.
It is the source for the capstone report, the poster and the presentation.
Each section can go into the report as a chapter or a sub-section.

- Hardware lead: Mridul Negi. Hardware engineer: Atishay.
- Status date: 2 December 2026.
- All numbers come from the CAD source (`hardware/scad/`), the firmware, the git history or bench measurements.
- A number that nobody measured is marked **not measured**. A statement that is probable but not proven is marked **(unconfirmed)**.

---

## Contents

1. What Braillix is
2. System architecture
3. The mechanism in detail
4. Design evolution
5. Cost
6. Manufacturing
7. Firmware and the simulator
8. Testing, results and limits
9. Facts for the poster
10. Glossary

---

## 1. What Braillix is

Braillix is a low-cost refreshable braille cell. A braille character is a cell of six dots in two columns of three.
Each dot is up or down, so one cell can show 2^6 = 64 patterns. Braillix raises and lowers its six dots on command.
A teacher or a computer sends a letter, and a reader feels the letter on the reading surface.
The device then changes to the next letter.

### 1.1 The main idea: one motor for six dots

Commercial refreshable braille displays use one piezoelectric actuator for each dot. The project README records a
price of 2,000 to 6,000 US dollars for such displays. Braillix uses a different principle:

- **One stepper motor** turns **one cam disc**.
- The disc carries **six circular tracks**, one track for each dot.
- Each track has high sections and low sections.
- A rigid arm (the **linkage**) rests on each track. The arm carries a dot at its other end.
- When the track under an arm is high, the arm rises and its dot comes up through the reading surface.

The disc has **64 angular positions**, called **slices**. Each slice is 360 / 64 = 5.625 degrees wide.
Each slice carries exactly one of the 64 dot patterns. To show a letter, the motor turns the disc to the slice that holds
that letter's pattern. One motor therefore sets all six dots at once.

![Mechanism overview](img/mechanism.png)

*The cam disc below, the six linkages above it and the reading surface on top. One linkage (gold) stands on a high
section, so its dot is up. Image rendered from the CAD.*

![Exploded mechanism](img/exploded_mechanism.png)

*Exploded view of the mechanism, rendered from the CAD.*

### 1.2 Gray-code order

The slices do not hold the patterns in counting order (0, 1, 2, 3 ...). They hold them in **Gray-code order**.
In Gray-code order, two neighbouring slices differ in exactly one dot. This gives three results:

1. Between two neighbouring slices, only one dot moves. The dots flicker less during a change.
2. The motor lifts at most one dot for each slice step, so it needs less torque.
3. Calibration becomes simple: each of the 64 slices shows a different pattern, so the pattern that a person sees tells
   the firmware where the disc is (see section 7.1).

The cam, the firmware and the simulator use the same order. In the firmware, the cam carries `gray(i)` at slice `i`.

### 1.3 Which track drives which dot

The six feet sit 60 degrees apart around the disc. Each dot uses the foot that points the same way as the dot sits in the
cell, so the six arms fan outward and never cross (section 4, v7.0).

| Dot | Cam track (0 = innermost) | Foot angle | Track centre radius |
|---|---|---|---|
| 1 | 2 | 120 deg | 18.20 mm |
| 2 | 3 | 180 deg | 19.90 mm |
| 3 | 4 | 240 deg | 21.60 mm |
| 4 | 1 | 60 deg | 16.50 mm |
| 5 | 0 | 0 deg | 14.80 mm |
| 6 | 5 | 300 deg | 23.30 mm |

Source: `dot_track`, `dot_phase` and `track_r()` in `hardware/scad/mech_layout.scad`.
The slowest-changing bit of the pattern drives the innermost track, because the innermost track has the shortest arc for
each slice (section 4, v6.3).

---

## 2. System architecture

Braillix has two kinds of modules:

- The **brain pod**: the controller. It holds the ESP32, the buttons and the power input.
- The **muscle cell**: one braille character. It holds the motor, the cam, the six arms and the dots.

The brain pod and a muscle cell join through a **5-pin pogo dock** on their side walls.
More muscle cells can dock in a chain in the future (section 2.4).

```
 LAPTOP / PHONE           BRAIN POD                          MUSCLE CELL
 ┌───────────┐  WiFi   ┌──────────────────┐  5-pin pogo  ┌───────────────────────────┐
 │ web page  │ ──────► │ ESP32 DevKit     │ ───────────► │ MCP23017 I/O expander 0x20│
 │ (browser) │         │ 3 buttons        │ GND SCL 5V   │ ULN2003 driver            │
 └───────────┘         │ I2C level shifter│ SDA GND      │ 28BYJ-48 stepper motor    │
                       │ 5 V DC jack      │              │ cam, 6 arms, comb, dots   │
                       └──────────────────┘              └───────────────────────────┘
```

### 2.1 Brain pod

| Part | Function |
|---|---|
| ESP32 DevKit (30-pin, USB-C) | Runs the firmware. Serves the web page over WiFi. Sends motor steps over I2C. |
| Three push buttons (Prev, Select, Next) | Local control. Connected to GPIO 32, 33 and 25. |
| I2C logic level shifter | Converts the 3.3 V signals of the ESP32 to the 5 V bus of the cells. |
| 5 V DC jack | Power input from a 5 V, 3 A adapter. |
| Printed PETG shell, lid and switch bar | The enclosure, 58 mm tall, level with the cell. |

The ESP32 works at 3.3 V. The cell works at 5 V. The level shifter sits between them, so the ESP32 never sees 5 V on
a pin. The ESP32 GPIO 21 is SDA and GPIO 22 is SCL.

### 2.2 Muscle cell

| Part | Function |
|---|---|
| MCP23017 I/O expander breakout (7Semi BO-10180), address 0x20 | Receives commands over I2C. Drives the four motor coils. Reads the Hall sensor. |
| ULN2003 driver module | Switches the motor coil current. The MCP23017 pins cannot drive the coils directly. |
| 28BYJ-48 stepper motor, 5 V | Turns the cam. Gear ratio 63.68395 : 1, so 4075.77 half-steps make one turn. |
| Cam disc (resin) | Carries the six tracks and the 64 slices. Diameter 48.4 mm. |
| Six arms (resin) | Followers. Foot on the cam, dot on top. Each arm is a different shape. |
| Comb (PETG) | Guides the arms. Holds each foot over its track. |
| Finger sheet (PETG) | Six printed spring tongues. They push each arm down onto the cam. |
| Dot tile (resin) | The reading surface with the six dot holes. Glued into the top plate. |
| Top plate, base plate, box (PETG) | Structure. Box outside size 68 x 68 x 58 mm. |
| A3144 Hall sensor and magnet | Homing (optional; not fitted in the current demo, see 3.7). |

MCP23017 pin use:

| MCP23017 pin | Connection |
|---|---|
| A0 to A3 | ULN2003 IN1 to IN4 (motor coils) |
| B0 | Hall sensor output (internal pull-up on) |
| A0, A1, A2 address pads | Not bridged: address 0x20 |

### 2.3 The 5-pin pogo dock

The brain pod and the cell connect through spring-loaded pogo pins in a 5-pin row. The pin order is:

**GND - SCL - 5V - SDA - GND**

This order is **mirror-tolerant**:

- The 5 V pin is in the centre. It stays in the centre if the connector is turned round.
- Both end pins are GND. GND always meets GND.
- A reversed connector only exchanges SCL and SDA. That damages nothing. The firmware scan tries both pin orders and
  reports "SWAPPED" if it finds the cell that way.

The dock window in the box wall is 10 x 8 mm. That size limits the dock to about 6 conductors, which is one more reason
for the I2C bus (4 signals) instead of direct motor wires (section 2.4).

### 2.4 Why one MCP23017 in every cell

The first prototype drove the four motor wires directly from four ESP32 pins. That needs 4 wires for each motor plus a
Hall wire, so two cells need 10 signal wires through the dock. The dock cannot carry that.

With one MCP23017 in every cell:

- The bus between modules is always **4 wires** (5V, GND, SDA, SCL), for any number of cells.
- Every cell is identical. A new cell needs only a different address (three solder pads give 0x20 to 0x27).
- One I2C bus addresses up to 8 cells. The ESP32 has a second I2C controller for 9 to 16 cells, and an I2C multiplexer
  (TCA9548A) reaches 64. These figures come from the project log (2026-08).
- The cost is about one MCP23017 breakout for each cell. The cell uses only 5 of its 16 pins.

Two rules come with this choice: the bus pull-up resistors are at the brain end only (many cells in parallel would load
the bus too much), and the cells refresh one after another, not at the same time.

### 2.5 Power budget

- Supply: one 5 V, 3 A adapter in the brain pod.
- The project log estimates about 11 motors at the same time on the 3 A supply. **Not measured.**
- The motor current must not flow through the ESP32 regulator. The 5 V rail feeds the cells directly through the centre
  pogo pin.
- Because the cells move one after another, the supply only needs to carry one moving motor at a time.
- Measured on the bench: the MCP23017 board receives 5 V through the dock (2026-12-01).

---

## 3. The mechanism in detail

### 3.1 The cam disc

| Value | Number | Source |
|---|---|---|
| Disc diameter | 48.4 mm | `cam_disc_dia` = 2 x (14.0 + 6 x 1.7) |
| Tracks | 6, each 1.6 mm wide, 0.1 mm apart | `track_width`, `track_gap` |
| Innermost track inner edge | radius 14.0 mm | `inner_radius` |
| Slices | 64, each 5.625 degrees | `CAM_SLICES` |
| Lift (bump height) | 0.5 mm | `pin_lift` |
| Ramp fraction of a slice | 0.2 | `angular_ramp_fraction` |
| Shaft bore | blind socket, 8.1 mm deep, double-D for the motor shaft | v8.5 change log |
| Homing magnet | 3 mm dia x 1.5 mm, in a 3.2 x 1.6 mm pocket at radius 17.35 mm | `homing_mag_*` |
| Material | Resin (SLA), from an outside vendor | |

The resin cam that the team owns was rebuilt in CAD to 0.000 mm on every track (2026-11-30). Two taller cams with 0.7 mm
lift are ready in CAD (`braille_cam_lift07.scad`) but are **not printed**.

![Cam underside](img/cam_underside.png)

*Underside of the cam with the hub and the magnet pocket.*

Each track is a ring of flat high sections, flat low sections and ramps between them. A ramp takes 20 % of a slice.
The flat part of a slice (the **dwell**) is where the foot rests when the disc stops.

### 3.2 The arms (linkages)

Each arm is a rigid part with three regions:

- The **foot**: rests on its cam track. Width 1.4 mm across the track, length 2.5 mm.
- The **beam**: the horizontal part between the foot and the dot. Section 1.0 mm wide x 3.0 mm tall.
- The **dot**: a 1.5 mm dome that rises through the reading surface.

The arm is a push-rod, not a lever. The foot and the dot rise by the same distance, so the 0.5 mm cam lift becomes a
0.5 mm dot rise. The arms are 10.4 to 17.9 mm long. Each arm has a different shape, so each arm carries count dots on its
underside (1 to 6) to show which track it belongs to.

The beam height of 3.0 mm makes the arm 27 times stiffer than the first 1.0 x 1.0 mm design. A 0.1 N finger press bends
it 0.058 mm (was 1.567 mm). Source: the arm-section table in `mech_layout.scad`.

### 3.3 The comb

The foot rests on the turning disc. It is not fixed to the disc, so friction drags the foot sideways. The **comb** stops
this. The comb is a 54 x 54 mm PETG plate that sits on the base plate above the disc. It has:

- a **wall slot** on both sides of every arm, cut from the real arm shapes, so an arm cannot turn or slide sideways;
- a **floor** under every arm, so a released arm rests level during assembly;
- a **foot hole** under every arm, through which the foot reaches the cam;
- an orientation dot and four M2 screws into the base plate.

The final foot hole (2026-11-30):

| Feature | Value | Reason |
|---|---|---|
| Fit along the arm | 0.10 mm per side | Locates the arm along its length, so it cannot seesaw |
| Fit across the arm | 0.45 mm per side | The wall slot already holds the arm sideways |
| Entry chamfer (top of floor) | 0.4 mm at 45 degrees | The foot finds its hole without help |
| Bed-face chamfer | 0.55 mm at 45 degrees | First printed layers squash wide; the chamfer removes the squashed edge |
| Print orientation | Upside down (wall tops on the bed) | The foot holes become the last layers, which print true |

Print time 59 minutes, 12.07 g of PETG. A looser backup (`comb_loose`, 0.20 mm along the arm) is also sliced.

![Fit strip v4 sections](img/foot_fit_v4_sections.png)

*Sections through the fit strip v4 blocks that decided the 0.55 mm chamfer.*

#### The seesaw

With 0.6 mm of play at the foot along the arm (the old round 2.6 mm hole), the arm could rock end over end like a seesaw.
The dot end then moved 2 to 3 times as far as the foot slid. That is more than the whole 0.5 mm dot lift, so a dot could
read as down when it was up. The 0.10 mm fit reduces the play from about +/-0.6 mm to +/-0.1 mm.

### 3.4 The finger sheet (return springs)

A dot must go down again when its track goes low. A **return spring** pushes each arm down onto the cam.

The finger sheet is one flat printed PETG sheet under the top plate. Six **tongues** are cut into it. A raised **head**
under each tongue tip presses on its arm's beam.

| Value | Number |
|---|---|
| Frame thickness (clamped) | 1.40 mm (7 layers of 0.2 mm) |
| Tongue thickness | 0.80 mm (normal) or 1.00 mm (stiff) |
| Tongue width / length | 3.0 mm / 14.0 mm, root to head centre |
| Gap around each tongue | 1.0 mm |
| Preload | 0.8 mm (the head pushes the beam 0.8 mm below its free height) |
| Head contact point | 0.4 mm from the foot centre, toward the dot |
| Tongue tip (paddle) | widens from 3.0 to 4.0 mm, carries a 4.0 x 1.6 mm head |
| Root fillet | radius 1.0 mm |
| Screw holes | 2.8 mm for M2.5, so the sheet cannot drift |

Why a soft printed spring and not coil springs: a stiff spring presses the foot onto the turning cam like a brake pad.
The return force only has to bring a dot down. The cam, not the spring, holds a raised dot up against the finger.
Six 0.30 mm-wire coil springs needed about 85 mN·m of motor torque; the 28BYJ-48 gives about 30 mN·m. The cell stalled.

Why the head presses near the foot: the force then goes straight down into the cam and does not tilt the arm.
At 1.5 mm from the foot, the head tipped the dot end down (seen on the bench, 2026-11-27). The beam ends just past the
foot, so 0.4 mm is the farthest point on flat beam.

Why the head is short along the arm (1.6 mm) but wide across it (4.0 mm): sideways width keeps the head on the 1.0 mm
beam if the sheet shifts (now +/-1.5 mm of margin, was +/-0.8 mm). A longer head would press farther toward the dot and
bring the seesaw back. The top-plate pockets limit the width: each pocket is 6.0 mm wide, which leaves 1.0 mm of gap on
each side of a 4.0 mm paddle. A 0.5 mm gap rubbed in an earlier version.

![Finger sheet paddles](img/finger_sheet_paddles.png)

*The finger sheet with the 4.0 mm paddle heads.*

![Finger head close-up](img/finger_head_closeup.png)

*One tongue as it prints. The dark block is the head: it spans the full paddle width and is 1.6 mm long along the arm.*

![Finger ridge before and after](img/finger_ridge_before_after_side.png)

*The head moved from 1.5 mm to 0.4 mm from the foot (2026-11-27).*

### 3.5 Top plate and dot tile

- The top plate is PETG. It has a 0.8 mm finger-pad recess over the middle. The dots come up through that recessed
  reading surface.
- The six dot holes are in a small **resin dot tile**, 15 x 15 x 3.2 mm, glued into a pocket in the top plate. Resin is
  used here because a 0.4 mm nozzle prints 1.7 mm holes small and rough.
- The underside has a pocket over every finger-sheet tongue: 1.5 mm clear on all sides and 2.0 mm deep, so a weak
  tongue never rubs.
- Dot down: dome top flush with the reading surface. Dot up: 0.5 mm proud (design value).

### 3.6 Braille geometry against the standard

| Value | Braille standard | Braillix | Note |
|---|---|---|---|
| Dot diameter | 1.44 to 1.60 mm | 1.5 mm | In range |
| Dot height | 0.46 to 0.50 mm | 0.5 mm (design) | In range at design value |
| Dot pitch in a cell | about 2.3 to 2.5 mm | 2.6 x 2.6 mm | About 11 % over; uniform |
| Cell-to-cell pitch | 6.1 to 6.5 mm | 68 mm (one cell per box) | Not a multi-cell display yet |

Source: `docs/BRAILLE_READABILITY.md` and `mech_layout.scad`. The pitch is 2.6 mm and not 2.34 mm because the dot pitch
was set when coil springs sat around each dot and needed a 0.4 mm wall between bores.

### 3.7 Homing

The firmware must know the disc angle. The design uses a magnet in the disc underside and an A3144 Hall switch in the
base plate. The firmware turns the disc forward until the sensor first sees the magnet. That edge is position zero.

The current demo cell runs **without** the Hall sensor (the sensor fit was a problem in assembly). Instead:

1. The disc is aligned by hand or by the quick calibration (section 7.1).
2. The firmware saves the disc position to flash after every move.
3. At power-on, the firmware restores that position.

This works only if nobody turns the disc by hand while the power is off.

---

## 4. Design evolution

The table lists the major changes in date order. Each row gives what changed, the failure or finding that caused it,
and the result. Full detail is in `CHANGES.md` and the git history (286 commits).

| Date | Change | Why | Result |
|---|---|---|---|
| 2026-05-02 | First CAD set: cam disc, laser-cut metal linkages, top and base plates, box | Concept | Several fit errors found by review (cam pocket 35 mm for a 36.4 mm cam; standoffs did not match) and fixed |
| 2026-05-31 | ESP32 pod redesigned as a matching brick | One shape for pod and cell | Modular look |
| 2026-06-03 | Disc inner radius 8 to 12 mm | Linkages bound at the small radius | Feet run freely |
| 2026-06-14 (v6.3) | Bit order reversed: slowest bit on the innermost track | The inner track's flat dwell was 0.88 mm, narrower than the 1.0 mm foot; a dot would sit half up | Worst dwell 1.67 mm |
| 2026-07-26 (v7.0) | Feet spread 60 degrees apart round the disc | With all feet on one line the arms crossed (14 clashing pairs) and needed 6 levels, 11.5 mm of height in a 6.5 mm space | All six arms at one height; arms 2.6 mm apart; arms shorter |
| 2026-07-26 (v7.1) | Return springs moved onto the dot axis (2 mm micro springs) | A spring at mid-arm did not act where the dot is | Dot diameter fell to 1.5 mm (standard) |
| 2026-07-29 (v7.2) | Top plate to PETG; only a small resin dot tile | The plate was 19.85 of 23.8 cm³ of resin | Resin volume 19.85 to 4.38 cm³; dots now flush when down (a 0.8 mm height bug fixed) |
| 2026-07-29 (v7.3) | Full pre-assembly audit | Check before a demo | 5 blocking defects found and fixed in v7.5 (Hall pocket missing, motor ear, buttons, ESP32 fit, magnet pocket under the tracks) |
| 2026-08-25 | Gray-code slice order; comb restored, gripping the foot | One dot change for each step; arms dragged sideways | Less torque, no arm drift |
| 2026-08-26 (v8.5) | Motor on the box floor, whole stack 14 mm lower; blind cam bore | Shaft clash found in the simulator | No part projects through the cam |
| 2026-09-01 (R-07) | Each track gets its own ramp; dot lift 0.8 to 0.5 mm; disc grows (inner radius 12 to 14 mm) | Ramps too steep on the inner track; 0.8 mm dot was 60 % over standard | All tracks under the 30 degree pressure-angle limit |
| 2026-09-01 | Dot columns 4.8 to 2.6 mm apart | The cell was twice as wide as braille | 2.6 x 2.6 mm cell |
| 2026-09-01 | Arm section 1.0 x 1.0 to 1.0 x 3.0 mm | A light touch bent the arm 3x the dot height | 27x stiffer |
| 2026-09-01 | Spring wire 0.30 to 0.20 mm | Six springs needed about 87 mN·m; the motor gives about 30 | About 5x softer |
| 2026-10-20 | One 5 V MCP23017 breakout per cell; one level shifter at the brain | Dock carries only 4 to 6 conductors; scaling to many cells | Fixed 4-wire bus |
| 2026-10-23 | 3 x 1.5 mm homing magnet; one-cell resin batch file | Available magnet size | One upload: cam, 6 arms, tile, comb |
| 2026-11-08 | Printed PETG finger sheet replaces the coil springs | Coil springs still too stiff for the motor | No spring parts to buy |
| 2026-11-16/17 | Own printing set-up on a Kobra 2 Neo (OrcaSlicer, OctoPrint) | Fast iteration in-house | Parts printed in hours, not days |
| 2026-11-18 | Comb moved from resin to PETG (R3 comb with floor and walls) | Arms fell over during assembly | Arms stand on their own |
| 2026-11-20/23 | WiFi bench firmware; electronics frame; v2 box, sled and pogo yoke | Bench test without USB; hold the boards in the box | Cell tested from a phone |
| 2026-11-27 | Finger head moved from 1.5 to 0.4 mm from the foot; comb slots straightened | The head tipped the dot end down; slots were wedge-shaped | Dots no longer pushed down |
| 2026-11-28 | Finger preload 0.3 to 0.8 mm; top-plate tongue pockets 1.5 mm clear | Heads lost the arms; tongues rubbed | Arms held, no friction |
| 2026-11-30 | Comb v3: printed upside down; foot locates the arm along its length (0.10 mm) | The seesaw: +/-0.6 mm play at the foot | Play +/-0.1 mm |
| 2026-11-30 | Fit strips v3 and v4 (six blocks in one strip) | Find the hole size and the chamfer before printing a whole comb | 0.10 mm fit; 0.55 mm chamfer took the foot every time, 0.40 mm stuck now and then |
| 2026-11-30 | Finger heads widen to 4.0 mm paddles; root fillets R1.0 | Heads slipped off the beams sideways; three tongues cracked at the root | +/-1.5 mm sideways margin; less stress at the root |
| 2026-12-01/02 | I2C fault found and handled (section 8.3); firmware rides through short bus loss | The motor stopped at random | The motor pauses and continues |
| 2026-12-02 | ALL UP / ALL DOWN buttons; quick calibration from the dots seen; position saved to flash | Calibration by stepping was slow; the position was lost at every restart | Calibration in one step; survives power cycles |

---

## 5. Cost

### 5.1 Project budget

The cost analysis (`docs/gen_cost_analysis.js`, Indian market prices, Amazon.in, Robu.in and local shops) prices two
brain pods and two cells against a budget of Rs 10,000.

| Section | Rs |
|---|---|
| A. Brain pod electronics (2 units): ESP32 x2, 5 V 3 A adapters, USB-C cables, buttons | 1,510 |
| B. Cell electronics (2 cells + spares): 28BYJ-48 + ULN2003 x3, Hall modules x3, magnets | 885 |
| C. Prototyping hardware: breadboards, wiring | 460 |
| D. Fasteners and springs | 970 |
| E. 3D printing: PETG 1 kg, resin order, reprint allowance | 2,350 |
| F. Tools and consumables (soldering station, multimeter, calipers, hand tools) | 2,870 |
| G. Contingency and shipping | 850 |
| **Total** | **9,895** |

This table predates the MCP23017 decision. The MCP23017 breakouts and the level shifter are not in it.
The level shifter was listed at Rs 20 (Robocraze, 2026-10-21). The MCP23017 breakout price is **not recorded** in the
repository.

### 5.2 Cost of one cell (parts only, no tools)

| Item | Rs | Source |
|---|---|---|
| 28BYJ-48 motor + ULN2003 driver | about 160 | Rs 480 for 3 sets |
| Hall sensor | about 50 | Rs 150 for 3 |
| Resin parts (cam, 6 arms, tile) | about 410 to 500 | Rs 410 for the delivered batch (project log); CuCircuits quote Rs 500 minimum for one file |
| PETG parts (box, plates, comb, finger sheet) | **not measured**; under 100 g of a Rs 850 / kg spool | |
| MCP23017 breakout | **not recorded** | |

### 5.3 Why it is cheaper

- **One actuator for six dots.** A piezo display needs one actuator for each dot. Braillix needs one stepper motor for
  each cell. The motor and driver set costs about Rs 160.
- **Printed parts.** Most parts are PETG from an in-house printer. Only the parts with fine features (cam, arms, dot
  tile) are resin.
- **Resin volume cut.** Moving the top plate to PETG cut resin from 19.85 to 4.38 cm³ (v7.2).
- **Printed springs.** The finger sheet replaces six bought coil springs.
- **Standard parts.** ESP32, MCP23017, ULN2003 and 28BYJ-48 are common hobby parts sold in any Indian electronics
  market.

A per-cell price for commercial piezo braille cells is **not in the repository**. The report team must cite a source for
that comparison.

---

## 6. Manufacturing

### 6.1 Printer and material

- Printer: Anycubic Kobra 2 Neo (borrowed), 0.4 mm nozzle, PEI sheet. Saved Z offset -1.63 mm.
- Material: PETG.
- Slicer: OrcaSlicer. The sliced project files are kept on the project laptop, not on GitHub.

| Setting | Value |
|---|---|
| Layer height | 0.2 mm (resin-part test set at 0.1 mm) |
| Nozzle | 235 °C first layer, then 230 °C |
| Bed | 80 °C |
| Flow ratio | 0.95 |
| Infill | 40 % crosshatch |
| Walls | 5 |
| Top / bottom layers | 6 / 6 |
| Brim | Off (thin parts come off the PEI sheet more easily) |
| Supports | None (every overhang is handled in the CAD) |

### 6.2 Thin parts print solid

Five walls give about 2 mm of solid plastic from each edge. Six top and six bottom layers give 1.2 mm of solid at the
top and at the bottom. So infill only appears where a part is thicker than about 4 mm in plan and taller than 2.4 mm.
Share of plastic that is 40 % infill, measured from the G-code:

| Part | Infill share |
|---|---|
| Finger sheet | 0 % (fully solid) |
| Yoke frame, sled | 0 % |
| Base plate | 3.9 % |
| Top plate | 5.6 % |
| Comb | 11 % (corner blocks only; all slots and holes are solid) |

### 6.3 Resin parts

The cam, the six arms and the dot tile are SLA resin parts from an outside vendor in Chandigarh. They need resin because
of small features: 1.6 mm tracks with 0.5 mm bumps, 1.0 mm wide arms, and 1.5 mm dot holes. A PETG test set of the
resin parts was also printed at 0.1 mm layers (2026-11-18). A new resin order is the last option because of cost and
delivery time.

### 6.4 Tolerance lessons

- **First-layer squash.** The first layers press into the bed and spread wide, so holes on the bed face print small.
  A 45 degree chamfer on every bed-face opening removes the squashed edge. 0.55 mm worked every time; 0.40 mm sometimes
  stuck.
- **Print the critical face last.** The comb prints upside down so the foot holes are the top layers and print true.
- **Test strips before whole parts.** A strip of six variant blocks (16 minutes) answers a fit question that a full
  comb (59 minutes) cannot answer six times.
- **PETG holes print small.** Slots use 0.30 mm clearance for each side. The resin arms measure 1.1 to 1.2 mm, not the
  1.0 mm in the CAD.
- **Thin springs need care.** Let the bed cool below 35 °C before removing a finger sheet. Hot PETG bends and stays bent.
- **Watertight meshes.** Chamfers built from a slightly rotated 11-sided cone avoid near-duplicate vertices, so every STL
  is closed.

---

## 7. Firmware and the simulator

### 7.1 Bench firmware (`firmware/bench_wifi/bench_wifi.ino`)

This firmware runs the current cell. It runs on the ESP32 in the brain pod.

| Feature | Description |
|---|---|
| Web page | `http://braillix.local` on the local WiFi. Works from a phone. Falls back to its own access point if the WiFi is missing. |
| Over-the-air update (OTA) | New firmware uploads over WiFi; no USB cable needed. |
| Letters and words | Buttons a to z, a text box that spells a word letter by letter with a set hold time. |
| ALL UP / ALL DOWN | All six dots up, or all six down. Fast check of every dot. |
| Quick calibration | Tick the dots that are up now and press one button. Each slice shows a different pattern, so the firmware computes where the disc is. |
| Fine calibration | Jog the motor by 8 half-steps or by one slice, then Save. Flip direction if the letters come out mirrored. |
| Position memory | The disc position is saved to flash after every move and restored at power-on. |
| Motor control | 900 µs per half-step (700 µs stalls), speed ramp from 1500 µs over 60 steps at both ends, 40-step backlash approach so every move ends going forward, shortest path to the target slice. |
| I2C recovery | On a failed write, the firmware resets the bus. If the bus stays down, the motor pauses on the same step and retries every 20 ms, so the position stays correct. It stops only after 3 s without a bus. |
| Diagnostics | Bus scan with automatic SDA/SCL swap, adjustable bus speed, a line-hold test for multimeter checks, error counters, reset reason and a live log. |
| Buttons | Prev / Next turn the motor; Select starts homing or stops the motor. |

One full turn takes about 3.7 s at 900 µs per half-step (4075.77 half-steps). The firmware never turns more than half a
turn for a letter, so a letter change takes at most about 1.9 s plus the backlash approach.

### 7.2 The simulator

- Address: https://mridulnegi2005.github.io/Capstone/ (GitHub Pages). Source in `sim/3d/`.
- A 3D model of the cell and the brain pod in the browser (three.js). It runs the real cam profile from
  `sim/braillix_params.json`, which comes from the same numbers as the CAD.
- It turns text into braille, shows which slice the disc must go to, and animates the arms.
- It can drive real hardware over **USB (Web Serial)** or **Bluetooth (Web Bluetooth)**. It sends the command
  `!s N` (go to state N, 0 to 63).

**Limit:** that link works with the older firmware `firmware/braille_cell/braille_cell.ino`, which drives the motor from
ESP32 pins directly. The current cell uses the MCP23017 and the bench firmware, which has a web page but no Serial or
Bluetooth command link. So the simulator cannot drive the current cell yet. Porting the `!s N` protocol to the MCP23017
firmware is future work (section 8.5).

---

## 8. Testing, results and limits

### 8.1 Mechanical tests

| Test | Result |
|---|---|
| Foot-fit strip v3 (along-arm fit 0.10 to 0.35 mm) | The foot slid into all six from the hole side. The bed side would not take it. |
| Foot-fit strip v4 (chamfer 0.25 / 0.40 / 0.55 mm, both print orientations) | 0.55 mm upside down took the foot every time; 0.40 mm stuck now and then. Chosen: 0.55 mm, upside down. |
| Comb slot-floor bridge (printed upside down) | No sag. |
| Finger sheet 0.8 mm (first paddle-less version) | Three tongues cracked at the root; heads slipped off the beams. Led to paddles and root fillets. |
| Dot 2 response, 2026-12-02 | Correct on G, H, J, K, M and others; wrong or half-up on some letters. Cause: the disc position was lost after many restarts (section 8.4). |

### 8.2 Electrical tests

| Test | Result |
|---|---|
| One full turn through the MCP23017 | 4,096 half-steps, zero I2C errors |
| Continuous running, cell assembled | 20 s, 20 s and 40 s runs; one long run without errors after reassembly |
| Bus speed 1 kHz to 100 kHz while faulty | No difference: the fault was not signal speed |
| 5 V at the MCP23017 board | 5 V present |

### 8.3 The I2C fault (1 to 2 December 2026)

The motor stopped at random. The MCP23017 dropped off the bus and came back. The investigation, in order:

1. The board's own counters showed thousands of I2C errors, in bursts.
2. Power was correct: 5 V at the MCP23017 board, and its power LED was on.
3. Continuity and short checks across the pogo pins were correct.
4. The firmware held SDA and SCL low. The meter saw 0 V at the pogo pins and at the MCP23017 board pins, so the signals
   reached the board.
5. On the chip legs, RESET read 5 V and the address legs read 0 V, which is correct.
6. With the motor out of the box, the bus worked. Long continuous runs failed after about 20 s; short moves with pauses
   did not fail. After a lock-up, only a full power cycle brought the chip back.

Most probable cause **(unconfirmed)**: the motor output wires (A0/A1 and A2/A3 are twisted pairs) touch where the
heat-shrink is open, so two outputs drive against each other, the chip overloads and locks up. Plugging or touching the
pogo dock while powered can also damage or lock the chip.

Actions taken:

- Firmware: the motor pauses and retries on bus loss instead of stopping (section 7.1).
- Assembly rules: power off before docking or undocking; close the heat-shrink on every joint; route the wires so the
  motor cannot press them.
- After a lock-up: unplug the main power for 5 s.

### 8.4 Known limits

- **One cell only.** Cell pitch is 68 mm; a real braille line needs 6.1 to 6.5 mm.
- **Dot pitch 2.6 mm**, about 11 % over standard.
- **No Hall sensor fitted** in the demo cell. The position is kept in flash and is lost if the disc is turned by hand.
- **Some dots return slowly.** A dot can stay slightly up until a finger presses it. Cause **not confirmed** (weak
  finger-sheet force or friction in the tile hole).
- **Intermittent I2C fault** handled in firmware but not fully proven fixed in hardware.
- **Simulator** cannot drive the MCP23017 cell yet.

### 8.5 Future work

1. A custom PCB for the cell (KiCad design exists in the project log, with MCP23017, ULN2003 and a 3.3 V regulator) to
   replace the hand wiring and its shorts.
2. Fit the Hall sensor for automatic homing at every power-on.
3. Multi-cell chain: second cell at address 0x21; pogo connectors on both side walls.
4. Port the simulator's `!s N` protocol (USB and Bluetooth) to the MCP23017 firmware, so the website drives the real cell.
5. Taller 0.7 mm lift cam (already in CAD) if the 0.5 mm dot is hard to feel.
6. Narrower cell pitch toward the braille standard.

---

## 9. Facts for the poster

- One motor sets all six dots.
- 64 cam slices = all 64 braille patterns, in Gray-code order (one dot changes per step).
- Cam disc 48.4 mm, six tracks, 0.5 mm dot lift.
- Dot 1.5 mm diameter, inside the 1.44 to 1.60 mm braille standard.
- Cell box 68 x 68 x 58 mm.
- 4-wire bus to every cell (5V, GND, SDA, SCL) through a mirror-tolerant 5-pin pogo dock.
- Up to 8 cells on one bus (address pads 0x20 to 0x27).
- Letter change in under 2 s.
- Project budget Rs 10,000 for two pods and two cells; costed total Rs 9,895.
- Arms 27x stiffer after redesign; seesaw play cut from +/-0.6 mm to +/-0.1 mm.
- Control from any phone browser over WiFi; firmware updates over the air.

---

## 10. Glossary

| Term | Meaning |
|---|---|
| Braille cell | A group of six dots, two columns of three. One cell shows one character. |
| Refreshable | The dots can change. A printed page of braille cannot. |
| Cam | A shaped part that turns rotation into up-and-down movement. |
| Track | One ring on the cam disc. It drives one dot. |
| Slice | One of the 64 angular positions of the disc. Each holds one dot pattern. |
| Dwell | The flat part of a slice, where the foot rests when the disc stops. |
| Ramp | The slope between a low and a high section of a track. |
| Gray code | An order of numbers in which neighbours differ in one bit (one dot). |
| Linkage / arm | The rigid part that carries a dot. Its foot rides on the cam. |
| Foot | The bottom end of an arm, resting on its track. |
| Comb | The PETG guide that holds each arm upright and over its track. |
| Finger sheet | The printed PETG sheet with six spring tongues that push the arms down. |
| Preload | How far a spring is pressed before the part moves. |
| Seesaw | An arm rocking end over end, so the dot end moves the wrong way. |
| Stepper motor | A motor that turns in exact small steps. The 28BYJ-48 makes 4075.77 half-steps per turn. |
| Half-step | The smallest motor step the firmware uses. |
| Backlash | Play in the motor gears. Approaching every target from one direction cancels it. |
| ULN2003 | A driver chip that switches the motor coil current. |
| MCP23017 | An I/O expander: 16 extra pins controlled over two I2C wires. |
| I2C | A two-wire bus (SDA data, SCL clock) for several chips to share. |
| Level shifter | Converts 3.3 V signals to 5 V signals and back. |
| Pogo pin | A spring-loaded contact pin. Two modules connect by pressing together. |
| Hall sensor | A sensor that switches when a magnet comes near. Used for homing. |
| Homing | Finding a known zero position of the disc. |
| ESP32 | The microcontroller in the brain pod, with WiFi and Bluetooth. |
| OTA | Over-the-air: firmware upload over WiFi. |
| PETG | The plastic used for the printed parts. Tougher than PLA. |
| SLA resin | Liquid resin cured by light. Prints finer features than PETG. |
| Infill / walls | The inside fill pattern and the solid outer lines of a printed part. |
| Chamfer | A 45 degree cut on an edge. |
| STL | The 3D mesh file format that slicers and most CAD programs open. |
