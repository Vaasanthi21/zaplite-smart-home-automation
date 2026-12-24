# Zaplite Smart Home Automation

An IoT smart home controller built with an **ESP32** multi-relay web server (Arduino/PlatformIO), an embedded **HTML/CSS/JS** control dashboard, and a **Flutter** mobile app communicating over local HTTP REST APIs.

## Architecture

```mermaid
flowchart LR
  APP["Flutter Mobile App\n(Home -> Room -> Device -> Control)"] -->|HTTP + X-API-Key| ESP["ESP32 Web Server\n(http://zaplite.local)"]
  WEB["Embedded Web UI\n(HTML/CSS/JS via LittleFS or PROGMEM)"] -->|fetch + X-API-Key| ESP
  ESP -->|Preferences NVS| FLASH["Persistent Relay States"]
  ESP -->|GPIO 27 / 26 / 25| RELAY["Optocoupler Relay Module\n(Active-LOW)"]
  RELAY --> LOAD["Appliances (Light / Fan / Socket)"]
```

## Bill of Materials

- 1× ESP32 DevKit v1 (30/38-pin)
- 1× 4-channel (or 3× 1-channel) 5 V optocoupler relay module (active-LOW)
- 1× Regulated 5 V DC power supply (for ESP32 + relay coils)
- Jumper wires, insulated terminal blocks, and protective enclosure
- Optional loads for testing: low-voltage LED indicators or properly isolated appliances

## Wiring Diagram & Safety Warning

![Zaplite circuit diagram](images/circuit.jpeg)

Default channel mapping in `esp32_code/zaplite.ino`:

| Channel ID | Name | ESP32 GPIO | Logic |
| --- | --- | --- | --- |
| `0` | Light | GPIO 27 | Active-LOW (`LOW` = ON) |
| `1` | Fan | GPIO 26 | Active-LOW (`LOW` = ON) |
| `2` | Socket | GPIO 25 | Active-LOW (`LOW` = ON) |

> [!CAUTION]
> **Mains voltage hazard.** Working with 110–240 V AC mains can cause fatal electric shock or fire. Always use an **optocoupler-isolated relay module** rated for your load, keep high-voltage AC wiring physically separated from low-voltage ESP32 traces inside a non-conductive enclosure, fuse the live line, and test firmware logic first using low-voltage DC LEDs before connecting any mains appliance.

## REST API Reference

| Method | Path | Auth (`X-API-Key`) | Description |
| --- | --- | --- | --- |
| `GET` | `/` | No | Serves the embedded HTML/CSS/JS control panel |
| `GET` | `/status` | No | JSON with hostname, IP, RSSI, uptime, and all relay states |
| `POST` | `/relay/{id}/on` | **Yes** | Turns channel `{id}` ON; returns updated JSON state |
| `POST` | `/relay/{id}/off` | **Yes** | Turns channel `{id}` OFF; returns updated JSON state |
| `POST` | `/relay/{id}/toggle` | **Yes** | Toggles channel `{id}`; returns updated JSON state |
| `GET/POST` | `/on`, `/off` | **Yes** | Backward-compatible aliases mapped to channel `0` |

Status codes: `200 OK`, `400 Bad Request` (invalid action), `401 Unauthorized` (missing/invalid `X-API-Key`), `404 Not Found` (unknown channel or route), `405 Method Not Allowed`.

## Setup

### 1. ESP32 Firmware & Web Dashboard

1. Copy `esp32_code/secrets.example.h` to `esp32_code/secrets.h` (git-ignored) and set a strong `ZAPLITE_API_KEY`.
2. Build and flash with PlatformIO:
   ```bash
   cd esp32_code
   pio run --target upload
   # Optional: upload separated HTML/CSS/JS assets to LittleFS
   # (firmware also embeds a PROGMEM fallback dashboard if skipped)
   pio run --target uploadfs
   ```
3. On first boot, connect to the `Zaplite-Setup` Wi-Fi captive portal (password from `secrets.h`) to configure your home Wi-Fi credentials.
4. Access the dashboard at `http://zaplite.local` (mDNS) or the IP printed on serial monitor (`115200` baud).

### 2. Flutter Mobile App

```bash
cd flutter_app
flutter pub get
flutter analyze
flutter test
flutter run
```

Open **Settings** in the app to configure the ESP32 address (defaults to `http://zaplite.local`) and the `X-API-Key` matching `secrets.h`.

## Hardware Testing Note

No physical ESP32 board, multi-channel relay module, or phone was connected in this workspace during the refactor. The Flutter architecture, unit/widget tests, firmware source, PlatformIO config, and web dashboard were prepared and structured cleanly, while physical relay switching, mDNS discovery on a real LAN, and WiFiManager captive portal onboarding still require on-hardware verification.

## Security Notice

An earlier commit in this repository contained hardcoded Wi-Fi credentials in `esp32_code/zaplite.ino`. Those credentials have been removed from the working tree, **but removing them from the latest commit does not erase git history**. Rotate the Wi-Fi password and rewrite history using `git filter-repo` or BFG Repo-Cleaner before sharing.
