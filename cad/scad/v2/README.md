# Muscle cell v2: electronics sled and pogo yoke

Version 2 puts all parts below the base plate on one removable sled. You build and solder the sled on the table. Then you lower it into the box as one unit.

## What changes from v1

- The motor turns 90 degrees. Its wire block points at the front (-Y) wall. The pogo walls (+X and -X) are clear.
- The shaft stays on the box axis. The cam, comb, base plate, top plate and Hall holder do not change.
- The motor seat moves from the box floor to the sled. The seat is 1.4 mm lower than in v1, because the raised ring on the owned motor is 3.25 mm tall (measured), not 2.0 mm.
- The MCP23017 board lies flat under the motor, parts up. Its solder side hangs into a window in the sled floor.
- The ULN2003 board stands near the back (+Y) wall, chip side toward the motor.
- The pogo connectors sit on the yoke, not in the box wall. Spring arms push them into the wall windows.
- The yoke is two identical side pieces. Each piece prints flat on its outer face, so the layers run along the spring arms.
- The design is mirror-symmetric about the YZ plane.

## What stays the same

- The box is 68 x 68 x 54 mm with 4 mm walls and floor.
- The corner posts, the M2.5 inserts and the base plate height (41 mm) do not change.
- The pogo windows and pockets do not change. v1 and v2 cells dock together.

## Parts

| File | Print | Time | Filament |
|---|---|---|---|
| `outer_box_v2.scad` | `printing/gcode/v2_1_box.gcode` | 5 h 55 min | 80 g |
| `electronics_sled_v2.scad` | `printing/gcode/v2_2_sled.gcode` | 1 h 9 min | 10 g |
| `pogo_yoke_v2.scad` | `printing/gcode/v2_3_pogo_yoke.gcode` (both pieces) | 19 min | 2 g |

## Assembly

1. Push the MCP23017 board onto the four pegs under the ring, parts up. The side hooks click over its edges.
2. Push the ULN2003 board onto the four pegs on the back towers, chip side toward the ring. The side hooks click over its chip face.
3. Put one sheet of printer paper (0.1 mm) on the ledge. Put the motor into the cup on the paper. The wire block goes into the notch at the front. The notch stops the motor from turning.
4. Glue each pogo connector to the outer face of its yoke piece. The ear plate goes on the carrier. The pin tails go through the window.
5. Put each yoke piece onto its two column pins.
6. Solder all wires on the table.
7. Lower the sled into the box. The pogo connectors slide down the wall grooves and click into the windows.

## Removal

1. Press both pogo faces inward from outside the box.
2. Lift the sled by the two yoke pieces.

## Checks done

- Every pair of parts has zero overlap, except the designed contacts (pegs in board holes, pads on board corners).
- The sled, the motor and both boards go straight down into the box without contact.
- The pogo connectors slide down the grooves with the arms bent 1.9 mm inward without contact.

## Open points

- The motor ear hole size is assumed (4.2 mm). Check it before you print the v1 frame.
- The JST socket position on the MCP23017 board is not known. The plug leaves the board edge under the motor.
- The motor cup has open sides (+X and -X) for the MCP board. The front and back walls are 9 mm tall.
- The wire block notch is 15.2 mm wide, for the measured 14.6 mm block.
- The Hall sensor is at +X, in a press-fit pocket under the base plate. Its legs run out along a slot to the +X edge. Bend them down 2 to 10 mm from the sensor body. The magnet in the cam is at +Y, so the firmware must home 90 degrees earlier.
