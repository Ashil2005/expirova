# ESP32-S3 Expiro Scan Station

This ESP-IDF skeleton drives an OV5640 autofocus camera, a cross-polarized PWM LED ring, SoftAP Wi-Fi provisioning, and JPEG uploads to the Expiro backend contract.

## Prerequisites

- ESP-IDF 5.x with target `esp32s3`
- ESP32-S3 board with PSRAM and an OV5640 module whose lens supports autofocus
- `espressif/esp32-camera` dependency resolved by `idf_component.yml`
- Backend mock running at an address reachable from the station

The official camera component requires **Component config -> Camera configuration -> Enable autofocus (OV5640)** in `idf.py menuconfig`. Enable PSRAM and set flash/PSRAM timing suitable for the selected board.

## Configure and flash

```bash
cd firmware/esp32_scan_station
idf.py set-target esp32s3
idf.py menuconfig
idf.py build flash monitor
```

In `menuconfig`, set a unique station ID, an HTTPS production backend URL, a non-default Wi-Fi provisioning proof of possession, the LED MOSFET PWM GPIO, and every OV5640 pin. The defaults deliberately leave camera pins unset because OV5640 carrier boards and custom PCBs do not share a safe universal GPIO map.

## Wi-Fi provisioning

On first boot the device starts a SoftAP named `EXPIRO_<MAC suffix>`. Provision station Wi-Fi with an Espressif-compatible provisioning client using the proof of possession selected in `menuconfig`. Credentials are retained in NVS. Development defaults are not production credentials.

## Electrical notes

- Use a regulated camera supply and common ground for camera, ESP32-S3, and LED driver.
- Switch the LED ring with a logic-level N-MOSFET and a constant-current LED driver; do not power it from the ESP32-S3.
- Fit the LED polarizer and camera polarizer at approximately 90 degrees. Fine-tune their relative angle using a representative glossy package while watching glare, then mechanically lock both films.
- Keep the ring near the optical axis, use a matte shroud, and avoid reflected room lighting reaching the lens.

## Backend frame contract

The station posts a raw `image/jpeg` body to:

```text
POST /v1/stations/{stationId}/frames
X-Capture-Id: capture-<random>
```

The endpoint is documented in `openapi.yaml` and implemented by `backend/mock`. Start the mock before flashing for a lab demonstration. The mock returns provisional fixtures; it does not execute the final YOLOv8, enhancement, frame-fusion, or PaddleOCR pipeline.
