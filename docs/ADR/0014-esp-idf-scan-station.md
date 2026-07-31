# ADR 0014: ESP-IDF for fixed scan stations

- Status: Accepted
- Date: 2026-07-31

## Context

The ESP32-S3 station needs PSRAM camera support, OV5640 autofocus integration, Wi-Fi provisioning, PWM lighting, and reliable HTTP uploads. The hardware topology is board-specific, so generic GPIO assumptions would risk camera or LED damage.

## Decision

Use ESP-IDF 5.x with the official `espressif/esp32-camera` component. Keep every OV5640 GPIO configurable through `menuconfig`, reject incomplete maps on boot, and provide a minimal SoftAP provisioning and raw-JPEG upload loop. Control the cross-polarized LED ring through a MOSFET using LEDC PWM.

## Consequences

Firmware integrates naturally with Espressif tooling and supports a production-ready path to secure provisioning and HTTPS. It is a skeleton: each selected OV5640 carrier still requires its own pin mapping, optical alignment, electrical review, and hardware-in-the-loop validation before deployment.
