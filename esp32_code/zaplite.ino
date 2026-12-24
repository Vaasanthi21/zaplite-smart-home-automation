/*
 * Zaplite Smart Home Automation — ESP32 Multi-Relay Firmware
 *
 * Features:
 * - Configurable multi-channel active-low relay array
 * - WiFiManager captive portal (no hardcoded Wi-Fi credentials)
 * - mDNS announcement at http://zaplite.local
 * - Shared-secret X-API-Key authentication on all control endpoints
 * - Persistent relay state across reboots via Preferences (NVS)
 * - REST API:
 *     GET  /status
 *     POST /relay/{id}/on|off|toggle
 *     GET|POST /on, /off (backward compatibility -> channel 0, auth required)
 * - Embedded web dashboard (LittleFS /data or PROGMEM fallback)
 * - Hardware watchdog timer and Wi-Fi auto-reconnect loop
 */

#include <Arduino.h>
#include <ArduinoJson.h>
#include <ESPmDNS.h>
#include <LittleFS.h>
#include <Preferences.h>
#include <WebServer.h>
#include <WiFi.h>
#include <WiFiManager.h>
#include <esp_task_wdt.h>

#include "secrets.h"
#include "web_dashboard.h"

static const char* MDNS_HOSTNAME = "zaplite";
static const uint32_t WDT_TIMEOUT_SECONDS = 15;
static const bool RELAY_ACTIVE_LOW = true;

struct RelayChannel {
  uint8_t id;
  const char* name;
  uint8_t pin;
  bool state;
};

// Single source of truth for relay pins and labels.
static RelayChannel kChannels[] = {
    {0, "Light", 27, false},
    {1, "Fan", 26, false},
    {2, "Socket", 25, false},
};
static const size_t kNumChannels = sizeof(kChannels) / sizeof(kChannels[0]);

static WebServer server(80);
static Preferences preferences;
static bool littleFsReady = false;
static unsigned long lastReconnectAttemptMs = 0;

static void addCorsHeaders() {
  const String origin(ZAPLITE_ALLOWED_ORIGIN);
  if (origin.length() > 0) {
    server.sendHeader("Access-Control-Allow-Origin", origin);
    server.sendHeader("Access-Control-Allow-Headers", "Content-Type, X-API-Key");
    server.sendHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
  }
}

static bool checkApiKey() {
  if (!server.hasHeader("X-API-Key")) {
    addCorsHeaders();
    server.send(401, "application/json", "{\"error\":\"Missing X-API-Key header\"}");
    return false;
  }
  const String provided = server.header("X-API-Key");
  if (provided != ZAPLITE_API_KEY) {
    addCorsHeaders();
    server.send(401, "application/json", "{\"error\":\"Invalid X-API-Key\"}");
    return false;
  }
  return true;
}

static void writeRelayHardware(RelayChannel& channel) {
  const int level = RELAY_ACTIVE_LOW
                        ? (channel.state ? LOW : HIGH)
                        : (channel.state ? HIGH : LOW);
  digitalWrite(channel.pin, level);
}

static void persistChannelState(const RelayChannel& channel) {
  String key = "ch" + String(channel.id);
  preferences.putBool(key.c_str(), channel.state);
}

static void setChannelState(size_t index, bool newState) {
  kChannels[index].state = newState;
  writeRelayHardware(kChannels[index]);
  persistChannelState(kChannels[index]);
  Serial.printf("[relay] CH%u (%s, GPIO%u) -> %s\n",
                kChannels[index].id,
                kChannels[index].name,
                kChannels[index].pin,
                newState ? "ON" : "OFF");
}

static int findChannelIndex(uint8_t id) {
  for (size_t i = 0; i < kNumChannels; ++i) {
    if (kChannels[i].id == id) {
      return static_cast<int>(i);
    }
  }
  return -1;
}

static void sendStatusJson() {
  JsonDocument doc;
  doc["hostname"] = MDNS_HOSTNAME;
  doc["ip"] = WiFi.localIP().toString();
  doc["rssi"] = WiFi.RSSI();
  doc["uptime_ms"] = millis();

  JsonArray channels = doc["channels"].to<JsonArray>();
  for (size_t i = 0; i < kNumChannels; ++i) {
    JsonObject ch = channels.add<JsonObject>();
    ch["id"] = kChannels[i].id;
    ch["name"] = kChannels[i].name;
    ch["pin"] = kChannels[i].pin;
    ch["state"] = kChannels[i].state;
  }

  String body;
  serializeJson(doc, body);
  addCorsHeaders();
  server.send(200, "application/json", body);
}

static void handleStaticOrFallback(const char* path, const char* mimeType) {
  if (littleFsReady && LittleFS.exists(path)) {
    File f = LittleFS.open(path, "r");
    server.streamFile(f, mimeType);
    f.close();
    return;
  }
  if (strcmp(path, "/index.html") == 0) {
    server.send_P(200, "text/html", ZAPLITE_INDEX_HTML);
    return;
  }
  server.send(404, "text/plain", "Asset not found");
}

static void handleRelayCommand(size_t index, const String& action) {
  if (action == "on") {
    setChannelState(index, true);
  } else if (action == "off") {
    setChannelState(index, false);
  } else if (action == "toggle") {
    setChannelState(index, !kChannels[index].state);
  } else {
    addCorsHeaders();
    server.send(400, "application/json", "{\"error\":\"Action must be on, off, or toggle\"}");
    return;
  }

  JsonDocument doc;
  doc["id"] = kChannels[index].id;
  doc["name"] = kChannels[index].name;
  doc["state"] = kChannels[index].state;
  String body;
  serializeJson(doc, body);
  addCorsHeaders();
  server.send(200, "application/json", body);
}

static void handleNotFound() {
  const String uri = server.uri();

  if (server.method() == HTTP_OPTIONS) {
    addCorsHeaders();
    server.send(204);
    return;
  }

  // Match POST /relay/{id}/{action}
  if (uri.startsWith("/relay/")) {
    if (server.method() != HTTP_POST) {
      addCorsHeaders();
      server.send(405, "application/json", "{\"error\":\"Use POST for relay control\"}");
      return;
    }
    if (!checkApiKey()) return;

    const String rest = uri.substring(7);  // after "/relay/"
    const int slashIdx = rest.indexOf('/');
    if (slashIdx <= 0) {
      addCorsHeaders();
      server.send(400, "application/json", "{\"error\":\"Expected /relay/{id}/{on|off|toggle}\"}");
      return;
    }

    const int id = rest.substring(0, slashIdx).toInt();
    const String action = rest.substring(slashIdx + 1);
    const int idx = findChannelIndex(static_cast<uint8_t>(id));
    if (idx < 0) {
      addCorsHeaders();
      server.send(404, "application/json", "{\"error\":\"Relay channel not found\"}");
      return;
    }
    handleRelayCommand(static_cast<size_t>(idx), action);
    return;
  }

  addCorsHeaders();
  server.send(404, "application/json", "{\"error\":\"Route not found\"}");
}

void setup() {
  Serial.begin(115200);
  delay(200);

  // Restore saved relay states from NVS before energizing outputs.
  preferences.begin("zaplite", false);
  for (size_t i = 0; i < kNumChannels; ++i) {
    String key = "ch" + String(kChannels[i].id);
    kChannels[i].state = preferences.getBool(key.c_str(), false);
    pinMode(kChannels[i].pin, OUTPUT);
    writeRelayHardware(kChannels[i]);
  }

  littleFsReady = LittleFS.begin(true);

  WiFiManager wifiManager;
  wifiManager.setConfigPortalTimeout(180);
  if (!wifiManager.autoConnect("Zaplite-Setup", ZAPLITE_AP_PASSWORD)) {
    Serial.println("[wifi] Captive portal timed out; restarting...");
    ESP.restart();
  }

  Serial.print("[wifi] Connected. IP: ");
  Serial.println(WiFi.localIP());

  if (MDNS.begin(MDNS_HOSTNAME)) {
    MDNS.addService("http", "tcp", 80);
    Serial.printf("[mdns] Reachable at http://%s.local\n", MDNS_HOSTNAME);
  }

  const char* headerKeys[] = {"X-API-Key"};
  server.collectHeaders(headerKeys, 1);

  server.on("/", HTTP_GET, []() { handleStaticOrFallback("/index.html", "text/html"); });
  server.on("/styles.css", HTTP_GET, []() { handleStaticOrFallback("/styles.css", "text/css"); });
  server.on("/app.js", HTTP_GET, []() { handleStaticOrFallback("/app.js", "application/javascript"); });
  server.on("/status", HTTP_GET, sendStatusJson);

  // Backward-compatible endpoints mapped to channel 0 (authentication required).
  server.on("/on", HTTP_ANY, []() {
    if (server.method() == HTTP_OPTIONS) { addCorsHeaders(); server.send(204); return; }
    if (!checkApiKey()) return;
    handleRelayCommand(0, "on");
  });
  server.on("/off", HTTP_ANY, []() {
    if (server.method() == HTTP_OPTIONS) { addCorsHeaders(); server.send(204); return; }
    if (!checkApiKey()) return;
    handleRelayCommand(0, "off");
  });

  server.onNotFound(handleNotFound);
  server.begin();
  Serial.println("[http] Server started on port 80.");

  esp_task_wdt_config_t wdtConfig = {
      .timeout_ms = WDT_TIMEOUT_SECONDS * 1000,
      .idle_core_mask = 0,
      .trigger_panic = true,
  };
  esp_task_wdt_reconfigure(&wdtConfig);
  esp_task_wdt_add(NULL);
}

void loop() {
  esp_task_wdt_reset();
  server.handleClient();

  if (WiFi.status() != WL_CONNECTED) {
    const unsigned long now = millis();
    if (now - lastReconnectAttemptMs >= 10000) {
      lastReconnectAttemptMs = now;
      Serial.println("[wifi] Disconnected; attempting reconnect...");
      WiFi.reconnect();
    }
  }
}
