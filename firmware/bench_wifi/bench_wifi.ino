/*
 * Braillix - one-cell bench test over WiFi (no USB needed)
 *
 * Same wiring as hall_mcp_test:
 *   ESP32 GPIO21 = SDA, GPIO22 = SCL (through the PCA9306)
 *   MCP23017 A0..A3 -> ULN2003 IN1..IN4,  B0 <- Hall module OUT
 *
 * Open http://braillix.local (or the IP printed on Serial at 115200).
 * If the WiFi in secrets.h is not reachable, the ESP32 makes its own
 * network "Braillix-test" (password = OTA_PASSWORD) at http://192.168.4.1
 * Firmware can be updated over WiFi with ArduinoOTA (OTA_PASSWORD).
 *
 * The simulator website drives this cell over USB (Web Serial, 115200 baud) and
 * over Bluetooth (Nordic UART service, device "Braillix-Cell"), with the same
 * text commands as firmware/braille_cell:
 *   !s N        go to cam state N (0..63); the website does the braille encoding
 *   !home       find the magnet (only with HALL_FITTED), otherwise reply at once
 *   !speed V A  V half-steps per second -> stepUs, A is ignored
 * The reply comes when the motor has ARRIVED: a ">" line on USB, a notify "ok"
 * on Bluetooth. A GitHub Pages page cannot call this board over http (mixed
 * content), so these two links are what the website uses.
 *
 * Needs the "Minimal SPIFFS (1.9MB APP with OTA)" partition scheme: the BLE stack
 * does not fit in the default 1.25 MB app partition.
 */
#include <WiFi.h>
#include <WebServer.h>
#include <ESPmDNS.h>
#include <ArduinoOTA.h>
#include <Wire.h>
#include <Preferences.h>
// Bluetooth needs the 1.9 MB app partition. Build with -DWITH_BLE=0 for a
// USB + WiFi image that fits the default 1.25 MB slot (and so can go over OTA).
#ifndef WITH_BLE
#define WITH_BLE 1
#endif
#if WITH_BLE
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLE2902.h>
#endif
#include "secrets.h"

// No Hall sensor in the cell now: the cam position is restored from flash.
const bool HALL_FITTED = false;

uint32_t i2cHz = 100000;   // /i2c?hz= changes it (1 kHz..400 kHz)
int SDA_PIN = 21, SCL_PIN = 22;   // scan() swaps them if nothing answers (wires crossed inside a closed box)
// Nav buttons: one leg to the GPIO, the diagonal leg to GND. Pressed reads LOW.
const int BTN_PIN[3] = {32, 33, 25};
const char *BTN_NAME[3] = {"Prev", "Select", "Next"};
bool btnDown[3];
unsigned long btnSince[3];
unsigned long btnCount[3];
bool seekHome = false;
const uint8_t IODIRA = 0x00, IODIRB = 0x01, GPPUB = 0x0D, GPIOB = 0x13, OLATA = 0x14;
const uint8_t HALF[8] = {0b0001, 0b0011, 0b0010, 0b0110, 0b0100, 0b1100, 0b1000, 0b1001};

// --- letters: same tables as firmware/braille_cell -------------------------
const double STEPS_PER_REV_REAL = 4075.7728;   // half-steps per cam turn (gear 63.68395:1)
const int CAM_SLICES = 64;
const uint8_t DOT_TO_BIT[7] = {0, 3, 2, 1, 4, 5, 0};   // bit = 5 - cam track of the dot
const char *LETTER_DOTS[26] = {"1","12","14","145","15","124","1245","125","24","245","13","123","134","1345","135",
                               "1234","12345","1235","234","2345","136","1236","2456","1346","13456","1356"};
const long BACKLASH = 40;   // every move ends going forward, the way homing approaches the magnet
bool homed = false;
long calOffset = 0;         // half-steps from the magnet edge to the centre of slice 0 (set on the bench)
int  calDir = 1;            // +1 if slice numbers grow going forward, -1 if not
long pendingFwd = 0;        // forward steps still to do after a backward overshoot
String spell; int wordIdx = 0; unsigned long holdMs = 1500, holdStart = 0;
char shown = 0; int shownDots = 0;
Preferences prefs;

WebServer server(80);
uint8_t mcp = 0;
int hall = -1;
unsigned long hallChanges = 0, i2cErrors = 0, lastHallPoll = 0;
int phase = 0, dir = 0;
long stepsLeft = 0, stepsDone = 0, position = 0;
unsigned long stepUs = 900, lastStep = 0, i2cDownSince = 0, retryAt = 0;
bool apMode = false;
const char *resetText = "";

String logBuf[24];
int logHead = 0, logCount = 0;
void logf(const char *fmt, ...) {
  char b[120];
  va_list a; va_start(a, fmt); vsnprintf(b, sizeof b, fmt, a); va_end(a);
  char line[140];
  snprintf(line, sizeof line, "[%7.1fs] %s", millis() / 1000.0, b);
  Serial.println(line);
  logBuf[logHead] = line;
  logHead = (logHead + 1) % 24;
  if (logCount < 24) logCount++;
}

bool wr(uint8_t reg, uint8_t val) {
  Wire.beginTransmission(mcp); Wire.write(reg); Wire.write(val);
  bool ok = Wire.endTransmission() == 0;
  if (!ok) i2cErrors++;
  return ok;
}
int rd(uint8_t reg) {
  Wire.beginTransmission(mcp); Wire.write(reg);
  if (Wire.endTransmission(false) != 0 || Wire.requestFrom(mcp, (uint8_t)1) != 1) { i2cErrors++; return -1; }
  return Wire.read();
}

void busReset() {
  Wire.end();
  pinMode(SDA_PIN, INPUT_PULLUP);
  pinMode(SCL_PIN, OUTPUT_OPEN_DRAIN);
  for (int i = 0; i < 9 && !digitalRead(SDA_PIN); i++) {   // clock out a slave stuck mid-byte
    digitalWrite(SCL_PIN, LOW); delayMicroseconds(5);
    digitalWrite(SCL_PIN, HIGH); delayMicroseconds(5);
  }
  pinMode(SCL_PIN, INPUT);
  Wire.begin(SDA_PIN, SCL_PIN, i2cHz);
  Wire.setTimeOut(20);
}

void scan() {
  stepsLeft = 0; dir = 0;
  mcp = 0;
  for (int pass = 0; pass < 2 && !mcp; pass++) {
    if (pass) { int t = SDA_PIN; SDA_PIN = SCL_PIN; SCL_PIN = t; }
    busReset();
    for (uint8_t a = 0x20; a <= 0x27 && !mcp; a++) {
      Wire.beginTransmission(a);
      if (Wire.endTransmission() == 0) mcp = a;
    }
  }
  if (!mcp) { logf("scan: NO MCP23017 found on either pin order (check 5V/GND at the MCP board)"); return; }
  logf("scan: SDA on GPIO%d, SCL on GPIO%d%s", SDA_PIN, SCL_PIN, SDA_PIN == 21 ? "" : " (SWAPPED: the wires are crossed)");
  bool ok = wr(IODIRA, 0x00) && wr(OLATA, 0x00) && wr(IODIRB, 0x7F) && wr(GPPUB, 0x01);
  logf("scan: MCP23017 at 0x%02X %s", mcp, ok ? "configured" : "WRITE FAILED");
  hall = -1;
}

unsigned long recoveries = 0;
bool recover() {
  busReset();
  recoveries++;
  bool ok = wr(IODIRA, 0x00) && wr(IODIRB, 0x7F) && wr(GPPUB, 0x01);
  logf("i2c: bus reset #%lu %s", recoveries, ok ? "recovered" : "FAILED");
  return ok;
}

// Linear ramp from START_US to stepUs over RAMP steps at both ends of a move.
const unsigned long START_US = 1500;
const long RAMP = 60;
unsigned long rampUs() {
  long k = min(stepsDone, stepsLeft);
  if (k >= RAMP || stepUs >= START_US) return stepUs;
  return START_US - (START_US - stepUs) * k / RAMP;
}

int letterState(char c) {
  if (c == ' ') return 0;
  if (c == '#') return 63;   // all six dots: the calibration position
  if (c < 'a' || c > 'z') return -1;
  int st = 0;
  for (const char *p = LETTER_DOTS[c - 'a']; *p; p++) st |= 1 << DOT_TO_BIT[*p - '0'];
  return st;
}
int letterDots(char c) {    // bit k = dot k+1, for the page
  if (c == '#') return 63;
  int m = 0;
  if (c >= 'a' && c <= 'z') for (const char *p = LETTER_DOTS[c - 'a']; *p; p++) m |= 1 << (*p - '1');
  return m;
}
int grayToBinary(int g) { int b = g; while (g >>= 1) b ^= g; return b; }   // the cam carries gray(i) at slice i

void startMove(int d, long steps);
void goToSlice(int slice) {
  double per = STEPS_PER_REV_REAL / CAM_SLICES;
  long rev = (long)floor((position - calOffset) / STEPS_PER_REV_REAL);
  long best = position, bestDist = LONG_MAX;
  for (long k = rev - 1; k <= rev + 1; k++) {
    long t = calOffset + lround(k * STEPS_PER_REV_REAL + calDir * slice * per);
    long d = labs(t - position);
    if (d < bestDist) { bestDist = d; best = t; }
  }
  if (best >= position) { pendingFwd = 0; if (best > position) startMove(1, best - position); }
  else { pendingFwd = BACKLASH; startMove(-1, position - best + BACKLASH); }
}
bool showLetter(char c) {
  if (!homed) { homed = true; position = 0; logf("home: not found yet, so the current position is home"); }
  int st = letterState(c);
  if (st < 0) return false;
  shown = c; shownDots = letterDots(c);
  int slice = grayToBinary(st);
  logf("letter '%c': dots %s, cam slice %d", c == ' ' ? '_' : c, c == ' ' ? "none" : c == '#' ? "all" : LETTER_DOTS[c - 'a'], slice);
  goToSlice(slice);
  return true;
}
void saveCal() { prefs.putLong("off", calOffset); prefs.putInt("dir", calDir); }

void startMove(int d, long steps) {
  if (!mcp) { logf("motor: no MCP23017, cannot move"); return; }
  dir = d; stepsLeft = steps; stepsDone = 0;
  logf("motor: %ld half-steps %s at %lu us/step", steps, d > 0 ? "forward" : "back", stepUs);
}
void stopMotor(const char *why) {
  seekHome = false;
  if (dir != 0) logf("motor: %s after %ld steps (position %ld)", why, stepsDone, position);
  if (dir != 0 && homed) prefs.putLong("pos", position);
  dir = 0; stepsLeft = 0;
  if (mcp) wr(OLATA, 0x00);
}

// Turns forward until the Hall output goes from "no magnet" to "magnet", at most 1.25 turns.
void findHome() {
  startMove(1, 5120);
  if (dir) { seekHome = true; logf("home: looking for the magnet"); }
}

void pollButtons() {
  for (int i = 0; i < 3; i++) {
    bool d = digitalRead(BTN_PIN[i]) == LOW;
    if (d == btnDown[i]) { btnSince[i] = millis(); continue; }
    if (millis() - btnSince[i] < 30) continue;   // debounce
    btnDown[i] = d; btnSince[i] = millis();
    if (!d) continue;
    btnCount[i]++;
    logf("button: %s pressed (%lu)", BTN_NAME[i], btnCount[i]);
    if (i == 1) { if (dir) stopMotor("stopped by Select"); else findHome(); }
    else startMove(i == 2 ? 1 : -1, 512);
  }
}

// --- website link (USB serial and Bluetooth) ---------------------------------
// The motor steps in loop(), so a command only STARTS a move. A link waits for a
// reply until dir returns to 0, and then gets it: that is the "arrived" signal
// the simulator holds its animation on.
const uint8_t LINK_USB = 1, LINK_BLE = 2;
uint8_t replyPending = 0;
char serialLine[64]; int serialLen = 0;

#if WITH_BLE
#define NUS_SERVICE "6E400001-B5A3-F393-E0A9-E50E24DCCA9E"
#define NUS_RX      "6E400002-B5A3-F393-E0A9-E50E24DCCA9E"   // browser -> board
#define NUS_TX      "6E400003-B5A3-F393-E0A9-E50E24DCCA9E"   // board -> browser
BLECharacteristic *bleTx = nullptr;
volatile bool bleConnected = false;
// The BLE callback runs in the Bluetooth task: it only copies the line here, and
// loop() handles it. Never move the motor or block from inside the callback.
portMUX_TYPE bleMux = portMUX_INITIALIZER_UNLOCKED;
char bleLine[64]; volatile bool bleLineReady = false;
#endif

void reply(uint8_t links) {
  if (links & LINK_USB) Serial.println(">");   // a line of its own, so a log line cannot hide it
#if WITH_BLE
  if ((links & LINK_BLE) && bleTx && bleConnected) { bleTx->setValue("ok"); bleTx->notify(); }
#endif
}

void handleCommand(String line, uint8_t link) {
  line.trim(); line.toLowerCase();
  if (!line.length()) { reply(link); return; }
  if (line.startsWith("!s ")) {
    int st = line.substring(3).toInt();
    if (st >= 0 && st < 64 && isDigit(line[3])) {
      spell = ""; wordIdx = 0;
      if (!homed) { homed = true; position = 0; logf("home: not found yet, so the current position is home"); }
      shown = '*'; shownDots = 0;
      for (int d = 1; d <= 6; d++) if (st >> DOT_TO_BIT[d] & 1) shownDots |= 1 << (d - 1);
      int slice = grayToBinary(st);
      logf("web: state %d, cam slice %d", st, slice);
      goToSlice(slice);
    }
  } else if (line == "!home") {
    if (HALL_FITTED) findHome();
  } else if (line.startsWith("!speed")) {
    int v = 0, a = 0;
    if (sscanf(line.c_str(), "!speed %d %d", &v, &a) >= 1 && v > 0) {
      stepUs = constrain(1000000L / v, 900L, 5000L);   // 700 us stalls this motor
      logf("speed: %lu us/step (asked for %d half-steps/s)", stepUs, v);
    }
  } else if (!line.startsWith("!")) {   // a word typed in a serial terminal
    spell = ""; for (char c : line) if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == ' ') spell += c; wordIdx = 0; holdStart = 0;
  }
  if (dir == 0) reply(link); else replyPending |= link;
}

void pollLinks() {
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n' || c == '\r') {
      if (serialLen) { serialLine[serialLen] = 0; serialLen = 0; handleCommand(String(serialLine), LINK_USB); }
    } else if (serialLen < (int)sizeof serialLine - 1) serialLine[serialLen++] = c;
  }
#if WITH_BLE
  if (bleLineReady) {
    char copy[64];
    portENTER_CRITICAL(&bleMux);
    memcpy(copy, bleLine, sizeof copy); bleLineReady = false;
    portEXIT_CRITICAL(&bleMux);
    handleCommand(String(copy), LINK_BLE);
  }
#endif
  if (replyPending && dir == 0) { reply(replyPending); replyPending = 0; }
}

#if WITH_BLE
class BleServerCB : public BLEServerCallbacks {
  void onConnect(BLEServer *) override { bleConnected = true; }
  void onDisconnect(BLEServer *) override {
    bleConnected = false;
    BLEDevice::startAdvertising();   // otherwise the cell is invisible after one use
  }
};
class BleRxCB : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *c) override {
    String v = String(c->getValue().c_str());
    portENTER_CRITICAL(&bleMux);
    strncpy(bleLine, v.c_str(), sizeof bleLine - 1); bleLine[sizeof bleLine - 1] = 0;
    bleLineReady = true;
    portEXIT_CRITICAL(&bleMux);
  }
};

void setupBle() {
  BLEDevice::init("Braillix-Cell");
  BLEServer *srv = BLEDevice::createServer();
  srv->setCallbacks(new BleServerCB());
  BLEService *svc = srv->createService(NUS_SERVICE);
  bleTx = svc->createCharacteristic(NUS_TX, BLECharacteristic::PROPERTY_NOTIFY);
  bleTx->addDescriptor(new BLE2902());
  BLECharacteristic *rx = svc->createCharacteristic(
      NUS_RX, BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_WRITE_NR);
  rx->setCallbacks(new BleRxCB());
  svc->start();
  BLEAdvertising *adv = BLEDevice::getAdvertising();
  adv->addServiceUUID(NUS_SERVICE);   // the browser filters on this service
  adv->setScanResponse(true);
  BLEDevice::startAdvertising();
  logf("ble: advertising as Braillix-Cell");
}
#endif

const char PAGE[] PROGMEM = R"HTML(<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>Braillix bench</title>
<style>
:root{--bg:#f6f5f2;--card:#fff;--ink:#1d1d1f;--mute:#6b6b70;--line:#e3e1dc;--ok:#1f8a4c;--bad:#c0392b;--acc:#2f5bd3}
@media(prefers-color-scheme:dark){:root{--bg:#141416;--card:#1e1e22;--ink:#ececf0;--mute:#9a9aa2;--line:#2e2e34}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:15px/1.45 system-ui,sans-serif;padding:16px}
main{max-width:760px;margin:auto;display:grid;gap:12px}h1{font-size:20px;margin:0}
.card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:10px}
.k{color:var(--mute);font-size:12px;text-transform:uppercase;letter-spacing:.04em}.v{font-size:18px;font-weight:600}
#hall{font-size:28px;font-weight:700;padding:18px;border-radius:10px;text-align:center;border:2px solid var(--line)}
#hall.on{background:var(--ok);color:#fff;border-color:var(--ok)}
button{font:inherit;padding:10px 14px;border-radius:8px;border:1px solid var(--line);background:var(--card);color:var(--ink);cursor:pointer}
button.p{background:var(--acc);color:#fff;border-color:var(--acc)}.row{display:flex;flex-wrap:wrap;gap:8px;align-items:center}
.bad{color:var(--bad)}.btn{padding:14px;border-radius:10px;border:2px solid var(--line);text-align:center;font-weight:700}.btn.on{background:var(--acc);color:#fff;border-color:var(--acc)}.btn small{display:block;font-weight:400;color:inherit;opacity:.75}progress{width:100%;height:10px}
pre{margin:0;font:12px/1.5 ui-monospace,monospace;white-space:pre-wrap;max-height:260px;overflow:auto}
input{font:inherit;width:90px;padding:8px;border-radius:8px;border:1px solid var(--line);background:var(--bg);color:var(--ink)}
</style></head><body><main>
<div class="row" style="justify-content:space-between"><h1>Braillix bench test</h1><span id="conn" class="k">connecting...</span></div>
<div class="card"><div id="hall">-</div><div class="k" style="margin-top:8px">Hall changes: <b id="hc">0</b></div></div>
<div class="card"><div class="k" style="margin-bottom:8px">Pod buttons (Prev: 1/8 turn back &middot; Select: find the magnet, or stop &middot; Next: 1/8 turn forward)</div>
<div class="grid"><div class="btn" id="b0">Prev</div><div class="btn" id="b1">Select</div><div class="btn" id="b2">Next</div></div></div>
<div class="card"><div class="row">
<button class="p" onclick="go('/home')">Find magnet</button>
<button class="p" onclick="go('/move?dir=1&steps=4096')">One turn forward</button>
<button class="p" onclick="go('/move?dir=-1&steps=4096')">One turn back</button>
<button onclick="go('/move?dir=1&steps=512')">1/8 turn</button>
<button onclick="go('/stop')">Stop</button><button onclick="go('/scan')">Rescan I2C</button>
<span>us/step <input id="us" type="number" min="700" max="5000" step="100" value="900" onchange="go('/speed?us='+this.value)"></span>
</div><div style="margin-top:10px"><progress id="pg" max="1" value="0"></progress>
<div class="k">motor: <b id="ms">idle</b> &middot; position <b id="pos">0</b> half-steps</div></div></div>
<div class="card"><div class="row" style="justify-content:space-between"><div class="k">Letters (find the magnet first, or Calibrate &rarr; Set this as home)</div><span class="k" id="hm">not homed</span></div>
<div class="row" style="margin-top:10px;align-items:flex-start;gap:18px">
<div><div id="cell"></div><div class="k" style="text-align:center;margin-top:6px">should be UP: <b id="sl">-</b></div></div>
<div style="flex:1;min-width:220px"><div class="row" id="abc" style="gap:5px"></div>
<div class="row" style="margin-top:10px"><input id="w" style="width:160px" placeholder="type a word"><span>ms per letter <input id="hold" type="number" value="1500" min="300" step="100"></span><button class="p" onclick="go('/word?w='+encodeURIComponent($('w').value)+'&hold='+$('hold').value)">Spell it</button></div>
<div id="wd" class="k" style="margin-top:6px"></div></div></div>
<details open style="margin-top:12px"><summary class="k">Quick calibrate: tick the dots that are UP right now</summary>
<div class="row" style="margin-top:8px"><label style="font-size:18px"><input type="checkbox" class="seen" value="1" style="width:22px;height:22px"> 1</label><label style="font-size:18px"><input type="checkbox" class="seen" value="2" style="width:22px;height:22px"> 2</label><label style="font-size:18px"><input type="checkbox" class="seen" value="3" style="width:22px;height:22px"> 3</label><label style="font-size:18px"><input type="checkbox" class="seen" value="4" style="width:22px;height:22px"> 4</label><label style="font-size:18px"><input type="checkbox" class="seen" value="5" style="width:22px;height:22px"> 5</label><label style="font-size:18px"><input type="checkbox" class="seen" value="6" style="width:22px;height:22px"> 6</label><button class="p" onclick="let m=0;document.querySelectorAll('.seen').forEach(b=>{if(b.checked)m|=1<<(b.value-1);b.checked=false});go('/cal?is='+m)">These are up: calibrate</button></div>
<div class="k" style="margin-top:6px">Half-up dots: tick them if they are more than half up. Then press ALL UP to check.</div></details>
<details style="margin-top:12px"><summary class="k">Fine calibrate by hand</summary>
<p style="margin:8px 0">1. Press <b>ALL UP</b>. 2. Move the motor with the buttons below until all six dots are fully up. Use +8/-8 to find where a dot starts to drop on each side, then stop in the middle. 3. Press <b>Save</b>. 4. Check <b>a</b>, <b>b</b> and <b>l</b>: if they are wrong but ALL UP is right, press Flip direction, then repeat from 1.</p>
<div class="row"><button onclick="jog(-1019)">-1/4 turn</button><button onclick="jog(-64)">-1 slice</button><button onclick="jog(-8)">-8</button><button onclick="jog(8)">+8</button><button onclick="jog(64)">+1 slice</button><button onclick="jog(1019)">+1/4 turn</button><button class="p" onclick="go('/cal?save=1')">Save: this is the letter shown</button><button onclick="go('/sethome')">Set this as home (no Hall)</button><button onclick="go('/cal?flip=1')">Flip direction</button><button onclick="go('/cal?reset=1')">Reset</button></div>
<div class="k" style="margin-top:6px">offset <b id="co">0</b> half-steps &middot; direction <b id="cd">+1</b></div></details></div>
<div class="card grid">
<div><div class="k">MCP23017</div><div class="v" id="mcp">-</div></div>
<div><div class="k">I2C errors / bus resets</div><div class="v" id="ie">0</div></div>
<div><div class="k">Last reset</div><div class="v" id="rr">-</div></div>
<div><div class="k">Uptime</div><div class="v" id="up">-</div></div>
<div><div class="k">WiFi</div><div class="v" id="wf">-</div></div>
<div><div class="k">Free memory</div><div class="v" id="hp">-</div></div>
</div>
<div class="card"><div class="k" style="margin-bottom:6px">Log</div><pre id="log"></pre></div>
</main><script>
const $=id=>document.getElementById(id);let miss=0;
function jog(n){go('/move?dir='+(n<0?-1:1)+'&steps='+Math.abs(n))}
'abcdefghijklmnopqrstuvwxyz'.split('').concat(['space','ALL UP']).forEach(c=>{const b=document.createElement('button');b.textContent=c=='space'?'ALL DOWN':c;b.style.minWidth='38px';if(c.length>1)b.className='p';b.onclick=()=>go('/letter?c='+(c=='space'?'%20':c=='ALL UP'?'%23':c));$('abc').appendChild(b)});
function cell(m){let h='<svg width="74" height="104" viewBox="0 0 74 104">';const xy=[[22,20],[22,52],[22,84],[52,20],[52,52],[52,84]];
xy.forEach((p,i)=>{const on=m>>i&1;h+='<circle cx="'+p[0]+'" cy="'+p[1]+'" r="11" fill="'+(on?'var(--acc)':'none')+'" stroke="'+(on?'var(--acc)':'var(--mute)')+'" stroke-width="2"/><text x="'+p[0]+'" y="'+(p[1]+4)+'" text-anchor="middle" font-size="11" fill="'+(on?'#fff':'var(--mute)')+'">'+(i+1)+'</text>'});return h+'</svg>'}
function go(u){fetch(u).then(tick)}
async function tick(){try{const s=await(await fetch('/status',{cache:'no-store'})).json();miss=0;
$('conn').textContent='live';$('conn').className='k';
const h=$('hall');h.textContent=s.hall<0?'no reading':(s.hall?'no magnet':'MAGNET DETECTED');h.className=s.hall==0?'on':'';
$('hc').textContent=s.hallChanges;$('mcp').textContent=s.mcp?'0x'+s.mcp.toString(16).toUpperCase():'NOT FOUND';
$('mcp').className='v'+(s.mcp?'':' bad');$('ie').textContent=s.i2cErrors+' / '+s.recoveries;$('ie').className='v'+(s.i2cErrors?' bad':'');
$('rr').textContent=s.reset;$('rr').className='v'+(s.reset=='BROWNOUT'?' bad':'');
$('up').textContent=Math.floor(s.uptime/1000)+' s';$('wf').textContent=s.ap?'own AP':(s.rssi+' dBm');
$('hp').textContent=Math.round(s.heap/1024)+' KB';$('pos').textContent=s.position;
const tot=s.stepsDone+s.stepsLeft;$('pg').max=tot||1;$('pg').value=s.stepsDone;
for(let i=0;i<3;i++){const b=$('b'+i);b.className='btn'+(s.btn[i]?' on':'');b.innerHTML=['Prev','Select','Next'][i]+'<small>'+(s.btn[i]?'PRESSED':'up')+' &middot; '+s.presses[i]+' presses</small>'}
$('ms').textContent=s.seek?'finding the magnet':s.moving?('moving '+(s.dir>0?'forward':'back')):'idle';
if(document.activeElement!==$('us'))$('us').value=s.stepUs;
$('cell').innerHTML=cell(s.dots);let up=[];for(let i=0;i<6;i++)if(s.dots>>i&1)up.push(i+1);
$('sl').textContent=s.shown?(s.shown+': '+(up.length?up.join(' '):'none')):'-';
$('hm').textContent=s.homed?'homed':'not homed';$('hm').className='k'+(s.homed?'':' bad');
$('co').textContent=s.calOff;$('cd').textContent=(s.calDir>0?'+':'')+s.calDir;
$('wd').textContent=s.word?('spelling "'+s.word+'": '+s.word.slice(0,s.wordIdx)+' | '+s.word.slice(s.wordIdx)):'';$('log').textContent=s.log.join('\n');
}catch(e){if(++miss>3){$('conn').textContent='OFFLINE (power lost or reset?)';$('conn').className='k bad'}}}
setInterval(tick,300);tick();
</script></body></html>)HTML";

void handleStatus() {
  String j = "{";
  j += "\"hall\":" + String(hall) + ",\"hallChanges\":" + String(hallChanges);
  j += ",\"mcp\":" + String(mcp) + ",\"i2cErrors\":" + String(i2cErrors) + ",\"recoveries\":" + String(recoveries);
  j += ",\"moving\":" + String(dir != 0 ? "true" : "false") + ",\"dir\":" + String(dir);
  j += ",\"stepsDone\":" + String(stepsDone) + ",\"stepsLeft\":" + String(stepsLeft);
  j += ",\"position\":" + String(position) + ",\"stepUs\":" + String(stepUs);
  j += ",\"reset\":\"" + String(resetText) + "\",\"uptime\":" + String(millis());
  j += ",\"ap\":" + String(apMode ? "true" : "false") + ",\"rssi\":" + String(WiFi.RSSI());
  j += ",\"homed\":" + String(homed ? "true" : "false") + ",\"shown\":\"" + (shown == ' ' ? String("space") : shown ? String(shown) : String("")) + "\"";
  j += ",\"dots\":" + String(shownDots) + ",\"calOff\":" + String(calOffset) + ",\"calDir\":" + String(calDir);
  j += ",\"word\":\"" + spell + "\",\"wordIdx\":" + String(wordIdx);
  j += ",\"seek\":" + String(seekHome ? "true" : "false") + ",\"btn\":[";
  for (int i = 0; i < 3; i++) j += String(i ? "," : "") + (btnDown[i] ? "1" : "0");
  j += "],\"presses\":[";
  for (int i = 0; i < 3; i++) j += String(i ? "," : "") + String(btnCount[i]);
  j += "],\"heap\":" + String(ESP.getFreeHeap()) + ",\"log\":[";
  for (int i = 0; i < logCount; i++) {
    int k = (logHead - logCount + i + 24) % 24;
    if (i) j += ",";
    j += "\"" + logBuf[k] + "\"";
  }
  j += "]}";
  server.send(200, "application/json", j);
}

void setupWeb() {
  server.on("/", [] { server.send_P(200, "text/html", PAGE); });
  server.on("/status", handleStatus);
  server.on("/move", [] {
    int d = server.arg("dir").toInt() >= 0 ? 1 : -1;
    long n = constrain(server.arg("steps").toInt(), 1, 40960);
    startMove(d, n);
    server.send(200, "text/plain", "ok");
  });
  server.on("/home", [] { findHome(); server.send(200, "text/plain", "ok"); });
  server.on("/stop", [] { spell = ""; wordIdx = 0; pendingFwd = 0; stopMotor("stopped"); server.send(200, "text/plain", "ok"); });
  server.on("/sethome", [] {   // no Hall sensor: call where the cam is now home, then calibrate by eye
    stopMotor("stopped"); position = 0; homed = true; pendingFwd = 0;
    prefs.putLong("pos", 0);
    logf("home: set by hand at the current position");
    server.send(200, "text/plain", "ok");
  });
  server.on("/letter", [] {
    String c = server.arg("c"); c.toLowerCase();
    if (c.length()) { spell = ""; wordIdx = 0; showLetter(c[0]); }
    server.send(200, "text/plain", "ok");
  });
  server.on("/word", [] {
    String w = server.arg("w"); w.toLowerCase(); spell = ""; for (char c : w) if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == ' ') spell += c; wordIdx = 0; holdStart = 0;
    holdMs = constrain(server.arg("hold").toInt(), 300, 10000);
    logf("word: '%s', %lu ms per letter", spell.c_str(), holdMs);
    server.send(200, "text/plain", "ok");
  });
  server.on("/cal", [] {
    if (server.hasArg("save")) {   // the cam is where the shown letter should be: remember it
      if (!homed) { homed = true; position = 0; }
      char c = shown ? shown : 'a';
      calOffset = position - lround(calDir * grayToBinary(letterState(c)) * STEPS_PER_REV_REAL / CAM_SLICES);
    }
    if (server.hasArg("is")) {   // the dots the user sees up right now (bit k = dot k+1) name the slice the cam is on
      int m = server.arg("is").toInt() & 63, st = 0;
      for (int d = 1; d <= 6; d++) if (m >> (d - 1) & 1) st |= 1 << DOT_TO_BIT[d];
      if (!homed) { homed = true; position = 0; }
      int slice = grayToBinary(st);
      calOffset = position - lround(calDir * slice * STEPS_PER_REV_REAL / CAM_SLICES);
      shown = 0; shownDots = 0;
      logf("calibration: dots seen up = mask %d, cam slice %d", m, slice);
      saveCal();
      logf("calibration: offset %ld half-steps, direction %+d (saved)", calOffset, calDir);
      server.send(200, "text/plain", "ok");
      return;
    }
    if (server.hasArg("flip")) calDir = -calDir;
    if (server.hasArg("reset")) { calOffset = 0; calDir = 1; }
    saveCal();
    logf("calibration: offset %ld half-steps, direction %+d (saved)", calOffset, calDir);
    if (!server.hasArg("save")) { if (!homed) { homed = true; position = 0; } showLetter(shown ? shown : 'a'); }
    server.send(200, "text/plain", "ok");
  });
  server.on("/scan", [] { scan(); server.send(200, "text/plain", "ok"); });
  server.on("/i2c", [] {
    i2cHz = constrain(server.arg("hz").toInt(), 1000, 400000);
    logf("i2c: %lu Hz", i2cHz);
    scan();
    server.send(200, "text/plain", "ok");
  });
  server.on("/hold", [] {   // line test: hold SDA or SCL low so the meter can follow it through the dock
    stopMotor("stopped"); Wire.end(); mcp = 0;
    pinMode(SDA_PIN, server.arg("sda") == "0" ? OUTPUT_OPEN_DRAIN : INPUT_PULLUP);
    pinMode(SCL_PIN, server.arg("scl") == "0" ? OUTPUT_OPEN_DRAIN : INPUT_PULLUP);
    if (server.arg("sda") == "0") digitalWrite(SDA_PIN, LOW);
    if (server.arg("scl") == "0") digitalWrite(SCL_PIN, LOW);
    delay(2);
    logf("hold: SDA(GPIO%d) %s reads %d, SCL(GPIO%d) %s reads %d (/scan to release)", SDA_PIN, server.arg("sda") == "0" ? "LOW" : "free", digitalRead(SDA_PIN),
         SCL_PIN, server.arg("scl") == "0" ? "LOW" : "free", digitalRead(SCL_PIN));
    server.send(200, "text/plain", "ok");
  });
  server.on("/speed", [] {
    stepUs = constrain(server.arg("us").toInt(), 700, 5000);
    logf("speed: %lu us/step", stepUs);
    server.send(200, "text/plain", "ok");
  });
  server.enableDelay(false);   // handleClient() otherwise sleeps 1 ms per call and starves the stepper
  server.begin();
}

void setupWifi() {
  WiFi.mode(WIFI_STA);
  WiFi.setHostname("braillix");
  WiFi.begin(WIFI_SSID_VALUE, WIFI_PASS_VALUE);
  unsigned long t = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - t < 15000) delay(200);
  if (WiFi.status() == WL_CONNECTED) {
    logf("wifi: connected, open http://braillix.local or http://%s", WiFi.localIP().toString().c_str());
  } else {
    apMode = true;
    WiFi.mode(WIFI_AP);
    WiFi.softAP("Braillix-test", OTA_PASSWORD);
    logf("wifi: home network not found; joined own AP Braillix-test, open http://192.168.4.1");
  }
  MDNS.begin("braillix");
  MDNS.addService("http", "tcp", 80);
  ArduinoOTA.setHostname("braillix");
  ArduinoOTA.setPassword(OTA_PASSWORD);
  ArduinoOTA.onStart([] { stopMotor("stopped for update"); });
  ArduinoOTA.begin();
}

void setup() {
  Serial.begin(115200);
  delay(500);
  switch (esp_reset_reason()) {
    case ESP_RST_POWERON: resetText = "power on"; break;
    case ESP_RST_BROWNOUT: resetText = "BROWNOUT"; break;
    case ESP_RST_SW: resetText = "software"; break;
    case ESP_RST_PANIC: resetText = "crash"; break;
    case ESP_RST_EXT: resetText = "reset button"; break;
    default: resetText = "other"; break;
  }
  logf("Braillix WiFi bench test, last reset: %s", resetText);
  prefs.begin("bench", false);
  calOffset = prefs.getLong("off", 0);
  calDir = prefs.getInt("dir", 1);
  if (prefs.isKey("pos")) {   // no Hall sensor: the cam is where the last move left it, unless it was turned by hand
    position = prefs.getLong("pos", 0); homed = true;
    logf("home: restored position %ld from the last move", position);
  }
  Wire.begin(SDA_PIN, SCL_PIN, i2cHz);
  Wire.setTimeOut(20);
  for (int i = 0; i < 3; i++) pinMode(BTN_PIN[i], INPUT_PULLUP);
  for (int i = 0; i < 10 && !mcp; i++) { if (i) delay(300); scan(); }   // the cell can power up after the ESP32
  setupWifi();
  setupWeb();
#if WITH_BLE
  setupBle();
#endif
  Serial.println(">");   // ready: the website waits for this after it opens the port
}

void loop() {
  ArduinoOTA.handle();
  server.handleClient();
  pollLinks();
  pollButtons();
  if (dir == 0 && wordIdx < (int)spell.length() && millis() - holdStart >= holdMs) {
    if (!showLetter(spell[wordIdx++])) holdStart = millis();
  }

  if (dir != 0 && micros() - lastStep >= rampUs() && (!i2cDownSince || (long)(micros() - retryAt) >= 0)) {
    lastStep = micros();
    int next = (phase + dir + 8) % 8;
    if (!wr(OLATA, HALF[next]) && !(recover() && wr(OLATA, HALF[next]))) {
      // The step did not reach the coils, so the position is still right: wait and retry the same step.
      if (!i2cDownSince) { i2cDownSince = millis() | 1; logf("motor: I2C lost at position %ld, pausing", position); }
      if (millis() - i2cDownSince > 3000) { i2cDownSince = 0; stopMotor("I2C lost for 3 s"); }
      retryAt = micros() + 20000;
      return;
    }
    if (i2cDownSince) { logf("motor: I2C back after %lu ms, continuing", millis() - i2cDownSince); i2cDownSince = 0; }
    phase = next;
    position += dir; stepsDone++;
    if (--stepsLeft <= 0) {
      if (pendingFwd > 0) { dir = 1; stepsLeft = pendingFwd; stepsDone = 0; pendingFwd = 0; }
      else { stopMotor(seekHome ? "home NOT found in 1.25 turns" : "done"); holdStart = millis(); }
    }
  }

  if (mcp && millis() - lastHallPoll >= 10) {
    lastHallPoll = millis();
    static int badReads = 0;
    int b = rd(GPIOB);
    if (b < 0 && ++badReads >= 5) { badReads = 0; recover(); }
    if (b >= 0) {
      badReads = 0;
      int h = b & 1;
      if (h != hall) {
        bool edge = hall == 1 && h == 0;
        if (hall != -1) hallChanges++;
        hall = h;
        logf("hall: %s (position %ld)", h ? "no magnet" : "MAGNET DETECTED", position);
        if (seekHome && edge) { stopMotor("home found"); position = 0; homed = true; pendingFwd = 0; logf("home: position set to 0"); }
      }
    }
  }
}
