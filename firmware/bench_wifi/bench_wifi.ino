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
 */
#include <WiFi.h>
#include <WebServer.h>
#include <ESPmDNS.h>
#include <ArduinoOTA.h>
#include <Wire.h>
#include "secrets.h"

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

WebServer server(80);
uint8_t mcp = 0;
int hall = -1;
unsigned long hallChanges = 0, i2cErrors = 0, lastHallPoll = 0;
int phase = 0, dir = 0;
long stepsLeft = 0, stepsDone = 0, position = 0;
unsigned long stepUs = 900, lastStep = 0;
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
  Wire.begin(SDA_PIN, SCL_PIN, 100000);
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

void startMove(int d, long steps) {
  if (!mcp) { logf("motor: no MCP23017, cannot move"); return; }
  dir = d; stepsLeft = steps; stepsDone = 0;
  logf("motor: %ld half-steps %s at %lu us/step", steps, d > 0 ? "forward" : "back", stepUs);
}
void stopMotor(const char *why) {
  seekHome = false;
  if (dir != 0) logf("motor: %s after %ld steps (position %ld)", why, stepsDone, position);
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
if(document.activeElement!==$('us'))$('us').value=s.stepUs;$('log').textContent=s.log.join('\n');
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
  server.on("/stop", [] { stopMotor("stopped"); server.send(200, "text/plain", "ok"); });
  server.on("/scan", [] { scan(); server.send(200, "text/plain", "ok"); });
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
  Wire.begin(SDA_PIN, SCL_PIN, 100000);
  Wire.setTimeOut(20);
  for (int i = 0; i < 3; i++) pinMode(BTN_PIN[i], INPUT_PULLUP);
  scan();
  setupWifi();
  setupWeb();
}

void loop() {
  ArduinoOTA.handle();
  server.handleClient();
  pollButtons();

  if (dir != 0 && micros() - lastStep >= rampUs()) {
    lastStep = micros();
    phase = (phase + dir + 8) % 8;
    if (!wr(OLATA, HALF[phase]) && !(recover() && wr(OLATA, HALF[phase]))) { stopMotor("I2C write FAILED"); return; }
    position += dir; stepsDone++;
    if (--stepsLeft <= 0) stopMotor(seekHome ? "home NOT found in 1.25 turns" : "done");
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
        if (seekHome && edge) { stopMotor("home found"); position = 0; logf("home: position set to 0"); }
      }
    }
  }
}
