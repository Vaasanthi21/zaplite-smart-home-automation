#ifndef ZAPLITE_SECRETS_H
#define ZAPLITE_SECRETS_H

// Copy this file to esp32_code/secrets.h (which is git-ignored) and set a strong key.
// Clients must pass this value in the X-API-Key header for control endpoints.
#define ZAPLITE_API_KEY "CHANGE_ME_TO_A_STRONG_RANDOM_KEY"

// Optional CORS origin for browser clients calling the ESP32 from another host.
// Leave empty ("") for same-origin access via http://zaplite.local.
#define ZAPLITE_ALLOWED_ORIGIN ""

// Captive portal password used only during initial WiFiManager setup (min 8 chars).
#define ZAPLITE_AP_PASSWORD "zaplite-setup"

#endif // ZAPLITE_SECRETS_H
