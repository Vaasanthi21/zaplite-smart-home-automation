# Zaplite Smart Home Automation System

## Overview
IoT-based smart home system using ESP32 and Flutter app to control electrical appliances remotely.

## Features
- Real-time device control via mobile app
- REST API communication (/on, /off)
- ESP32-based web server
- GPIO relay switching

## Architecture
Flutter App → HTTP Request → ESP32 → Relay → Appliance

## Tech Stack
- ESP32 (Arduino)
- Flutter (Dart)
- HTTP Protocol

## Demo
(Add your video link here)

## Setup
1. Upload code to ESP32
2. Connect relay to GPIO 27
3. Update IP in Flutter app
4. Run app