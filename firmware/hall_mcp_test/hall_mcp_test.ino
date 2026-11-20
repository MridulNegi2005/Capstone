/*
 * Braillix - one-cell bench test: ESP32 -> PCA9306 -> MCP23017 -> ULN2003 + Hall module
 *
 * Wiring this test expects:
 *   ESP32 GPIO21 = SDA, GPIO22 = SCL (through the PCA9306)
 *   MCP23017 A0..A3 -> ULN2003 IN1..IN4
 *   MCP23017 B0     <- Hall module OUT
 *
 * Serial Monitor: 115200 baud. Commands:
 *   m = motor one turn forward    r = one turn back    s = scan the I2C bus again
 * The Hall state prints every time it changes, and once a second.
 * No libraries needed: the MCP23017 registers are written directly.
 */
#include <Wire.h>

const int SDA_PIN = 21, SCL_PIN = 22;
const uint8_t IODIRA = 0x00, IODIRB = 0x01, GPPUB = 0x0D, GPIOB = 0x13, OLATA = 0x14;
uint8_t mcp = 0;
int lastHall = -1;
unsigned long lastPrint = 0, changes = 0;

bool wr(uint8_t reg, uint8_t val) {
  Wire.beginTransmission(mcp); Wire.write(reg); Wire.write(val);
  return Wire.endTransmission() == 0;
}
int rd(uint8_t reg) {
  Wire.beginTransmission(mcp); Wire.write(reg);
  if (Wire.endTransmission(false) != 0) return -1;
  if (Wire.requestFrom(mcp, (uint8_t)1) != 1) return -1;
  return Wire.read();
}

void scan() {
  Serial.println("\n--- I2C scan ---");
  mcp = 0; int n = 0;
  for (uint8_t a = 8; a < 120; a++) {
    Wire.beginTransmission(a);
    if (Wire.endTransmission() == 0) {
      Serial.printf("  found device at 0x%02X%s\n", a, (a >= 0x20 && a <= 0x27) ? "  <- MCP23017" : "");
      if (!mcp && a >= 0x20 && a <= 0x27) mcp = a;
      n++;
    }
  }
  if (!mcp) {
    Serial.println("  NO MCP23017 FOUND. Check, in this order:");
    Serial.println("   1. 5V and GND reach the MCP board (white plug VCC/GND)");
    Serial.println("   2. PCA9306: low side ref = ESP32 3V3, high side ref = 5V, GND common");
    Serial.println("   3. SDA and SCL not swapped (ESP32 21=SDA, 22=SCL)");
    Serial.println("   4. ESP32 GND joined to the 5V supply GND");
    return;
  }
  bool ok = wr(IODIRA, 0x00) && wr(OLATA, 0x00) && wr(IODIRB, 0x7F) && wr(GPPUB, 0x01);
  Serial.printf("  using MCP23017 at 0x%02X: %s\n", mcp, ok ? "configured OK" : "WRITE FAILED");
  Serial.println("  Bring the magnet to the Hall sensor and take it away.");
  lastHall = -1;
}

const uint8_t HALF[8] = {0b0001, 0b0011, 0b0010, 0b0110, 0b0100, 0b1100, 0b1000, 0b1001};
void turn(int dir) {
  if (!mcp) { Serial.println("no MCP23017, cannot drive the motor"); return; }
  Serial.println(dir > 0 ? "motor: one turn forward..." : "motor: one turn back...");
  int i = 0;
  for (int s = 0; s < 4096; s++) {
    i = (i + dir + 8) % 8;
    if (!wr(OLATA, HALF[i])) { Serial.println("I2C write failed while stepping"); break; }
    delayMicroseconds(1200);
  }
  wr(OLATA, 0x00);   // coils off, motor stays cool
  Serial.println("motor: done");
}

void setup() {
  Serial.begin(115200);
  delay(1500);
  Serial.println("\nBraillix bench test: MCP23017 + Hall + motor");
  Wire.begin(SDA_PIN, SCL_PIN, 100000);
  scan();
}

void loop() {
  if (Serial.available()) {
    char c = Serial.read();
    if (c == 'm') turn(1); else if (c == 'r') turn(-1); else if (c == 's') scan();
  }
  if (!mcp) { delay(50); return; }
  int b = rd(GPIOB);
  if (b < 0) { Serial.println("lost the MCP23017 (I2C read failed). Type s to scan again."); delay(1000); return; }
  int hall = b & 1;   // Hall modules pull OUT low when a magnet is near
  if (hall != lastHall) {
    if (lastHall != -1) changes++;
    Serial.printf("HALL: %s   (B0=%d, changes so far: %lu)\n", hall ? "no magnet" : "MAGNET DETECTED", hall, changes);
    lastHall = hall;
    lastPrint = millis();
  } else if (millis() - lastPrint > 1000) {
    Serial.printf("  ...hall %s\n", hall ? "no magnet" : "MAGNET");
    lastPrint = millis();
  }
  delay(20);
}
