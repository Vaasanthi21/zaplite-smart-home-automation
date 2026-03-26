#include <WiFi.h>
#include <WebServer.h>

// Your Wi-Fi credentials
const char* ssid = "Niha";
const char* password = "niha123456";

// Relay connected to GPIO 27
const int relayPin = 27;

// Track current light state (optional)
int currentLightState = 0;

// Create a web server on port 80
WebServer server(80);

void handleRoot() {
  server.send(200, "text/plain", "ESP32 Light Control Server");
}

void handleLightOn() {
  digitalWrite(relayPin, LOW);  // LOW turns relay ON (active low)
  currentLightState = 1;
  Serial.println("Light turned ON");
  server.send(200, "text/plain", "OK");
}

void handleLightOff() {
  digitalWrite(relayPin, HIGH);  // HIGH turns relay OFF (active low)
  currentLightState = 0;
  Serial.println("Light turned OFF");
  server.send(200, "text/plain", "OK");
}

void setup() {
  Serial.begin(115200);

  pinMode(relayPin, OUTPUT);
  digitalWrite(relayPin, HIGH);  // Start with light OFF

  Serial.print("Connecting to Wi-Fi: ");
  Serial.println(ssid);
  WiFi.begin(ssid, password);

  // Wait until connected
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }

  Serial.println("\nWi-Fi connected.");
  Serial.print("ESP32 IP address: ");
  Serial.println(WiFi.localIP());

  // Define routes
  server.on("/", handleRoot);
  server.on("/on", handleLightOn);
  server.on("/off", handleLightOff);

  // Start server
  server.begin();
  Serial.println("HTTP server started.");
}

void loop() {
  server.handleClient();  // Listen for HTTP requests
}