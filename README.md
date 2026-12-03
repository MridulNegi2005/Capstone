# Braillix

Braillix is a refreshable braille cell. It shows one braille character at a time,
and it changes that character on command. A single stepper motor moves all six
dots. The parts are 3D printed. The controller is an ESP32.

**Live mechanism simulator: https://mridulnegi2005.github.io/Capstone/**

The simulator runs the real cam profile. It reads the same numbers as the CAD
files. A motion that the printed cam cannot make is a motion the simulator cannot
show.

---

## What the device does

A braille character uses a cell of six dots. Each dot is up or down. Six dots give
64 different patterns. A reader identifies the character by touch.

Braillix raises and lowers those six dots on demand. A teacher sets a letter, and
a student reads it. The device then changes to the next letter.

Commercial refreshable braille displays cost between 2,000 and 6,000 US dollars.
They use piezoelectric actuators. Each dot needs its own actuator, and each
actuator is expensive. Braillix uses one motor and a shaped disc instead.

---

## How the mechanism works

The heart of the device is a **cam disc**. A cam is a shaped part that converts
rotation into linear movement.

### The disc

The disc carries six circular **tracks**. One track drives one dot. Each track has
high sections and low sections around its circumference.

The disc turns to 64 angular positions. Each position is one **slice**. Each slice
carries one of the 64 dot patterns.

### The follower

A **linkage** rests on each track. The linkage is a rigid crank. Its **foot** sits
on the track. Its other end carries the braille dot.

![The mechanism](docs/img/mechanism.png)

*The cam disc below, the six linkages above it, and the reading surface on top.
One linkage is gold. Its foot stands on a high section of its track, so its dot is
raised. The other five are down. The comb and the enclosure are left out of this
view.*

When the foot meets a high section, the linkage moves up. The dot rises above the
reading surface. When the foot meets a low section, the linkage moves down. The
dot becomes flush with the surface.

A return spring holds each linkage down against the disc.

### One motor for six dots

The six tracks turn together, because they are on one disc. One rotation of the
motor therefore sets all six dots at once. This removes the need for six
actuators.

The motor is a 28BYJ-48 stepper. It makes 4096 steps for each revolution. One
slice is 64 steps. The firmware turns the motor to the slice that holds the wanted
pattern.

### The guide

The foot rests on the disc. It does not clamp to it. A rotating disc therefore
drags the linkage sideways. A **comb** stops this. The comb is a fixed plate above
the disc. It has one closed pocket for each foot. The linkage slides up and down
in its pocket, and it cannot turn.

### Gray order

The slices do not carry the patterns in counting order. They carry them in **Gray
order**. In Gray order, two neighbour slices differ by exactly one bit. Only one
dot therefore moves for each step of the disc.

This gives two results. The dots do not flicker as much between letters. The motor
also lifts one dot at a time, not six, so it needs less torque.

The cam, the firmware and the simulator all share this order. All three must agree.

### Homing

A magnet sits in the underside of the disc. A hall sensor sits in the base plate
below it. The controller turns the disc until the sensor finds the magnet. That
angle is position zero. The controller counts steps from there.

---

## Repository layout

    Capstone/
    +-- hardware/                   the final design
    |   +-- stl/petg/                   parts printed in PETG (FDM)
    |   +-- stl/resin/                  parts printed in resin (cam, arms, dot tile, buttons)
    |   +-- scad/                       OpenSCAD source of every final part
    |   |   +-- mech_layout.scad            shared dimensions for the FDM parts
    |   |   +-- v2/                         the box, the electronics sled and the pogo yoke
    |   +-- assets/                     exact meshes of the resin parts already made
    |
    +-- firmware/                   what runs on the ESP32
    |   +-- bench_wifi/                 current firmware for the MCP23017 cell (web page)
    |   +-- braille_cell/               earlier firmware for the simulator link (USB, Bluetooth)
    |   +-- braille_mapping.py          text to dot patterns
    |
    +-- sim/                        the browser simulator
    |   +-- 3d/                         the page, the 3D models and the cam maths
    |
    +-- docs/                       the engineering record
        +-- HARDWARE_DESIGN.md          the hardware design, its history and its cost
        +-- college/                    reports and the presentation

`hardware/README.md` lists every part, its material and its quantity.

---

## Hardware

| Part | Detail |
|---|---|
| Controller (brain pod) | ESP32 DevKit, 30 pins, with three navigation buttons |
| Level shifter | PCA9306, 3.3 V on the ESP32 side, 5 V on the cell side |
| I/O expander (cell) | MCP23017 breakout at I2C address 0x20 |
| Motor | 28BYJ-48 stepper, 5 V |
| Driver | ULN2003 module |
| Homing sensor | A3144 hall sensor (optional: the cell keeps its position in flash) |
| Dock | 5-pin pogo connector: GND, SCL, 5 V, SDA, GND |
| Printed parts | PETG for the enclosure, the plates, the comb and the return springs; resin for the cam, the arms and the dot tile |

One cell needs four wires from the brain pod: 5 V, GND, SDA and SCL. More cells
connect to the same four wires. Each cell has its own MCP23017 address.

---

## Build and run

### 1. Connect the electronics

Disconnect all power first.

| From | To |
|---|---|
| ESP32 `GPIO 21` (SDA) | PCA9306 SDA1 |
| ESP32 `GPIO 22` (SCL) | PCA9306 SCL1 |
| PCA9306 SDA2, SCL2 | dock pins SDA and SCL |
| MCP23017 `A0` to `A3` | ULN2003 `IN1` to `IN4` |
| MCP23017 `B0` | hall sensor output |
| ESP32 `GPIO 32`, `33`, `25` | buttons Prev, Select, Next (other leg to GND) |

Caution: turn off the power before you connect or disconnect a cell. The dock
pins touch in a random order. A data pin that touches before ground can damage
the MCP23017.

### 2. Flash the firmware

1. Install the Arduino IDE and the Espressif ESP32 board package.
2. Copy `firmware/bench_wifi/secrets.example.h` to `secrets.h`. Enter the WiFi
   name, the WiFi password and an upload password.
3. Open `firmware/bench_wifi/bench_wifi.ino`. Select **ESP32 Dev Module**. Upload.
4. Open `http://braillix.local` on a device in the same network.

### 3. Calibrate

1. Look at the cell. Tick the dots that are up in **Quick calibrate**.
2. Push **These are up: calibrate**.
3. Push **ALL UP**. All six dots must come up. Push **ALL DOWN**. All six dots must
   go down.

The firmware saves the cam position after each move. Do not turn the cam by
hand while the power is off.

### 4. Rebuild a part

Install the OpenSCAD nightly build. Open a file in `hardware/scad/` and export it
as STL. The FDM parts share their dimensions through `mech_layout.scad`.
