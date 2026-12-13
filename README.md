# CyberPulse

CyberPulse is a multi-protocol wireless security, signal control, and monitoring system pairing a **Flutter** mobile application with an **ESP32-WROOM-32** hardware unit (`esp32_CP_DEVICE`) and **Firebase Realtime Database**.

## Key Capabilities

* **Multi-Protocol Signal Workflows:** Supports capture, management, and replay across **RFID/NFC (13.56 MHz, PN532)**, **Sub-GHz RF (315 / 433.92 MHz, CC1101)**, and **Infrared (38 kHz)**, alongside structured remote profile libraries.
* **Passive Signal Guard & Monitoring:** Surfaces real-time activity logs and unexpected wireless signal alerts in the mobile app.
* **Role-Based Experience:** Tailors interface depth for **Common Users** and **Students / Researchers**.
* **Cloud & Hardware Integration:** Uses Firebase Authentication and Firebase Realtime Database for user-scoped workspaces, device pairing (`activeUid`), and command/result synchronization, paired with onboard OLED/button controls and NVS local storage on the ESP32.

## Project Structure

* `lib/` — Flutter application screens, services (`IrService`, `device_pairing_guard.dart`, `device_user_service.dart`, and related modules), and state/UI logic.
* `android/` — Android platform configuration, resources, and Gradle build files.
* `windows/` — Windows desktop runner configuration.

## Getting Started

### Prerequisites

* Flutter SDK and Dart SDK configured for your development environment
* A Firebase project configured with Authentication and Realtime Database
* An ESP32-WROOM-32 unit (`esp32_CP_DEVICE`) running the CyberPulse firmware for live hardware testing

### Running the App

1. Install dependencies:
   ```bash
   flutter pub get
