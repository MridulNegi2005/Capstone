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

const int SDA_PIN = 21, SCL_PIN = 22;
const uint8_t IODIRA = 0x00, IODIRB = 0x01, GPPUB = 0x0D, GPIOB = 0x13, OLATA = 0x14;
const uint8_t HALF[8] = {0b0001, 0b0011, 0b0010, 0b0110, 0b0100, 0b1100, 0b1000, 0b1001};

WebServer server(80);
uint8_t mcp = 0;
int hall = -1;
unsigned long hallChanges = 0, i2cErrors = 0, lastHallPoll = 0;
int phase = 0;
volatile int dir = 0;
volatile long stepsLeft = 0, stepsDone = 0, position = 0;
volatile unsigned long stepUs = 1000;
unsigned long lastStep = 0;

// The web server runs on core 0; all I2C stays in loop() on core 1.
volatile int reqDir = 0; volatile long reqSteps = 0;
volatile bool reqStop = false, reqScan = false;
SemaphoreHandle_t logLock;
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
  xSemaphoreTake(logLock, portMAX_DELAY);
  logBuf[logHead] = line;
  logHead = (logHead + 1) % 24;
  if (logCount < 24) logCount++;
  xSemaphoreGive(logLock);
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
  busReset();
  for (uint8_t a = 0x20; a <= 0x27 && !mcp; a++) {
    Wire.beginTransmission(a);
    if (Wire.endTransmission() == 0) mcp = a;
  }
  if (!mcp) { logf("scan: NO MCP23017 found (check 5V/GND at the MCP board, SDA/SCL)"); return; }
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

void startMove(int d, long steps) {
  if (!mcp) { logf("motor: no MCP23017, cannot move"); return; }
  dir = d; stepsLeft = steps; stepsDone = 0;
  logf("motor: %ld half-steps %s at %lu us/step", steps, d > 0 ? "forward" : "back", stepUs);
}
void stopMotor(const char *why) {
  if (dir != 0) logf("motor: %s after %ld steps (position %ld)", why, stepsDone, position);
  dir = 0; stepsLeft = 0;
  if (mcp) wr(OLATA, 0x00);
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
.bad{color:var(--bad)}progress{width:100%;height:10px}
pre{margin:0;font:12px/1.5 ui-monospace,monospace;white-space:pre-wrap;max-height:260px;overflow:auto}
input{font:inherit;width:90px;padding:8px;border-radius:8px;border:1px solid var(--line);background:var(--bg);color:var(--ink)}
</style></head><body><main>
<div class="row" style="justify-content:space-between"><h1>Braillix bench test</h1><span id="conn" class="k">connecting...</span></div>
<div class="card"><div id="hall">-</div><div class="k" style="margin-top:8px">Hall changes: <b id="hc">0</b></div></div>
<div class="card"><div class="row">
<button class="p" onclick="go('/move?dir=1&steps=4096')">One turn forward</button>
<button class="p" onclick="go('/move?dir=-1&steps=4096')">One turn back</button>
<button onclick="go('/move?dir=1&steps=512')">1/8 turn</button>
<button onclick="go('/stop')">Stop</button><button onclick="go('/scan')">Rescan I2C</button>
<span>us/step <input id="us" type="number" min="700" max="5000" step="100" value="1000" onchange="go('/speed?us='+this.value)"></span>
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
$('ms').textContent=s.moving?('moving '+(s.dir>0?'forward':'back')):'idle';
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
  j += ",\"heap\":" + String(ESP.getFreeHeap()) + ",\"log\":[";
  xSemaphoreTake(logLock, portMAX_DELAY);
  for (int i = 0; i < logCount; i++) {
    int k = (logHead - logCount + i + 24) % 24;
    if (i) j += ",";
    j += "\"" + logBuf[k] + "\"";
  }
  xSemaphoreGive(logLock);
  j += "]}";
  server.send(200, "application/json", j);
}

void setupWeb() {
  server.on("/", [] { server.send_P(200, "text/html", PAGE); });
  server.on("/status", handleStatus);
  server.on("/move", [] {
    reqSteps = constrain(server.arg("steps").toInt(), 1, 40960);
    reqDir = server.arg("dir").toInt() >= 0 ? 1 : -1;
    server.send(200, "text/plain", "ok");
  });
  server.on("/stop", [] { reqStop = true; server.send(200, "text/plain", "ok"); });
  server.on("/scan", [] { reqScan = true; server.send(200, "text/plain", "ok"); });
  server.on("/speed", [] {
    stepUs = constrain(server.arg("us").toInt(), 700, 5000);
    logf("speed: %lu us/step", stepUs);
    server.send(200, "text/plain", "ok");
  });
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
  ArduinoOTA.onStart([] { reqStop = true; });
  ArduinoOTA.begin();
}

// Linear ramp from START_US to stepUs over RAMP steps at both ends of a move.
const unsigned long START_US = 2500;
const long RAMP = 200;
unsigned long rampUs() {
  long k = min((long)stepsDone, (long)stepsLeft);
  if (k >= RAMP || stepUs >= START_US) return stepUs;
  return START_US - (START_US - stepUs) * k / RAMP;
}

void webLoop(void *) {
  for (;;) {
    ArduinoOTA.handle();
    server.handleClient();
    vTaskDelay(1);
  }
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
  logLock = xSemaphoreCreateMutex();
  logf("Braillix WiFi bench test, last reset: %s", resetText);
  Wire.begin(SDA_PIN, SCL_PIN, 100000);
  Wire.setTimeOut(20);
  scan();
  setupWifi();
  setupWeb();
  xTaskCreatePinnedToCore(webLoop, "web", 8192, nullptr, 1, nullptr, 0);
}

void loop() {
  if (reqScan) { reqScan = false; scan(); }
  if (reqStop) { reqStop = false; stopMotor("stopped"); }
  if (reqDir) { startMove(reqDir, reqSteps); reqDir = 0; }

  if (dir != 0 && micros() - lastStep >= rampUs()) {
    lastStep = micros();
    phase = (phase + dir + 8) % 8;
    if (!wr(OLATA, HALF[phase]) && !(recover() && wr(OLATA, HALF[phase]))) { stopMotor("I2C write FAILED"); return; }
    position += dir; stepsDone++;
    if (--stepsLeft <= 0) stopMotor("done");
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
        if (hall != -1) hallChanges++;
        hall = h;
        logf("hall: %s (position %ld)", h ? "no magnet" : "MAGNET DETECTED", position);
      }
    }
  }
}
