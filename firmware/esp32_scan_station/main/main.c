#include <inttypes.h>
#include <stdio.h>
#include <string.h>

#include "driver/ledc.h"
#include "esp_camera.h"
#include "esp_camera_af.h"
#include "esp_event.h"
#include "esp_http_client.h"
#include "esp_log.h"
#include "esp_mac.h"
#include "esp_netif.h"
#include "esp_system.h"
#include "esp_wifi.h"
#include "freertos/FreeRTOS.h"
#include "freertos/event_groups.h"
#include "freertos/task.h"
#include "nvs_flash.h"
#include "wifi_provisioning/manager.h"
#include "wifi_provisioning/scheme_softap.h"

/*
WIRING DIAGRAM (set actual GPIO numbers in `idf.py menuconfig`):

ESP32-S3                  OV5640 autofocus module
3V3 --------------------> 3V3 / regulated camera supply
GND --------------------> GND
CONFIG_EXPIRO_CAM_PIN_XCLK -> XCLK
CONFIG_EXPIRO_CAM_PIN_SIOD -> SCCB SDA
CONFIG_EXPIRO_CAM_PIN_SIOC -> SCCB SCL
CONFIG_EXPIRO_CAM_PIN_D0..D7 -> D0..D7
CONFIG_EXPIRO_CAM_PIN_VSYNC -> VSYNC
CONFIG_EXPIRO_CAM_PIN_HREF -> HREF
CONFIG_EXPIRO_CAM_PIN_PCLK -> PCLK
Optional GPIO -----------> PWDN / RESET

LED RING: ESP32-S3 PWM GPIO -> gate resistor -> logic-level N-MOSFET gate.
The MOSFET switches the constant-current LED-ring supply. Join ESP32, camera,
and LED driver grounds at one low-impedance point; never drive the ring directly
from an ESP32 pin. Add a gate pulldown and fuse the LED supply.

CROSS-POLARIZER ASSEMBLY:
1. Mount a linear polarizer over the LED ring with its transmission axis at 0 degrees.
2. Mount a second linear polarizer in front of the OV5640 lens at 90 degrees.
3. Aim the ring close to the optical axis and rotate the lens film while viewing a
   glossy package until glare is minimized. Lock the film with a non-reflective holder.
4. Keep both films clean and repeat the rotation check after changing camera or ring geometry.
*/

static const char *TAG = "expiro_station";
static const EventBits_t WIFI_CONNECTED_BIT = BIT0;
static EventGroupHandle_t s_wifi_events;

static void set_ring_brightness(uint8_t percent) {
    const uint32_t max_duty = (1U << LEDC_TIMER_13_BIT) - 1U;
    const uint32_t duty = (max_duty * percent) / 100U;
    ESP_ERROR_CHECK(ledc_set_duty(LEDC_LOW_SPEED_MODE, LEDC_CHANNEL_1, duty));
    ESP_ERROR_CHECK(ledc_update_duty(LEDC_LOW_SPEED_MODE, LEDC_CHANNEL_1));
}

static void initialise_ring_light(void) {
    const ledc_timer_config_t timer = {
        .speed_mode = LEDC_LOW_SPEED_MODE,
        .duty_resolution = LEDC_TIMER_13_BIT,
        .timer_num = LEDC_TIMER_1,
        .freq_hz = 5000,
        .clk_cfg = LEDC_AUTO_CLK,
    };
    const ledc_channel_config_t channel = {
        .gpio_num = CONFIG_EXPIRO_LED_RING_GPIO,
        .speed_mode = LEDC_LOW_SPEED_MODE,
        .channel = LEDC_CHANNEL_1,
        .intr_type = LEDC_INTR_DISABLE,
        .timer_sel = LEDC_TIMER_1,
        .duty = 0,
        .hpoint = 0,
    };
    ESP_ERROR_CHECK(ledc_timer_config(&timer));
    ESP_ERROR_CHECK(ledc_channel_config(&channel));
    set_ring_brightness(0);
}

static bool camera_pin_map_is_complete(void) {
    return CONFIG_EXPIRO_CAM_PIN_XCLK >= 0 && CONFIG_EXPIRO_CAM_PIN_SIOD >= 0 &&
           CONFIG_EXPIRO_CAM_PIN_SIOC >= 0 && CONFIG_EXPIRO_CAM_PIN_D0 >= 0 &&
           CONFIG_EXPIRO_CAM_PIN_D1 >= 0 && CONFIG_EXPIRO_CAM_PIN_D2 >= 0 &&
           CONFIG_EXPIRO_CAM_PIN_D3 >= 0 && CONFIG_EXPIRO_CAM_PIN_D4 >= 0 &&
           CONFIG_EXPIRO_CAM_PIN_D5 >= 0 && CONFIG_EXPIRO_CAM_PIN_D6 >= 0 &&
           CONFIG_EXPIRO_CAM_PIN_D7 >= 0 && CONFIG_EXPIRO_CAM_PIN_VSYNC >= 0 &&
           CONFIG_EXPIRO_CAM_PIN_HREF >= 0 && CONFIG_EXPIRO_CAM_PIN_PCLK >= 0;
}

static esp_err_t initialise_camera(void) {
    if (!camera_pin_map_is_complete()) {
        ESP_LOGE(TAG, "Camera pin map is incomplete. Configure OV5640 GPIOs in menuconfig.");
        return ESP_ERR_INVALID_ARG;
    }
    const camera_config_t config = {
        .pin_pwdn = CONFIG_EXPIRO_CAM_PIN_PWDN,
        .pin_reset = CONFIG_EXPIRO_CAM_PIN_RESET,
        .pin_xclk = CONFIG_EXPIRO_CAM_PIN_XCLK,
        .pin_sccb_sda = CONFIG_EXPIRO_CAM_PIN_SIOD,
        .pin_sccb_scl = CONFIG_EXPIRO_CAM_PIN_SIOC,
        .pin_d0 = CONFIG_EXPIRO_CAM_PIN_D0,
        .pin_d1 = CONFIG_EXPIRO_CAM_PIN_D1,
        .pin_d2 = CONFIG_EXPIRO_CAM_PIN_D2,
        .pin_d3 = CONFIG_EXPIRO_CAM_PIN_D3,
        .pin_d4 = CONFIG_EXPIRO_CAM_PIN_D4,
        .pin_d5 = CONFIG_EXPIRO_CAM_PIN_D5,
        .pin_d6 = CONFIG_EXPIRO_CAM_PIN_D6,
        .pin_d7 = CONFIG_EXPIRO_CAM_PIN_D7,
        .pin_vsync = CONFIG_EXPIRO_CAM_PIN_VSYNC,
        .pin_href = CONFIG_EXPIRO_CAM_PIN_HREF,
        .pin_pclk = CONFIG_EXPIRO_CAM_PIN_PCLK,
        .xclk_freq_hz = 20000000,
        .ledc_timer = LEDC_TIMER_0,
        .ledc_channel = LEDC_CHANNEL_0,
        .pixel_format = PIXFORMAT_JPEG,
        .frame_size = FRAMESIZE_SVGA,
        .jpeg_quality = 12,
        .fb_count = 2,
        .grab_mode = CAMERA_GRAB_LATEST,
        .fb_location = CAMERA_FB_IN_PSRAM,
    };
    esp_err_t result = esp_camera_init(&config);
    if (result != ESP_OK) {
        ESP_LOGE(TAG, "Camera initialization failed: %s", esp_err_to_name(result));
        return result;
    }
    sensor_t *sensor = esp_camera_sensor_get();
    if (sensor == NULL || sensor->id.PID != OV5640_PID) {
        ESP_LOGE(TAG, "Expected OV5640 autofocus sensor, detected a different camera.");
        return ESP_ERR_NOT_FOUND;
    }
    if (!esp_camera_af_is_supported(sensor)) {
        ESP_LOGE(TAG, "The detected OV5640 does not expose a supported autofocus driver.");
        return ESP_ERR_NOT_SUPPORTED;
    }
    const esp_camera_af_config_t autofocus = {
        .mode = ESP_CAMERA_AF_MODE_AUTO,
        .timeout_ms = 2000,
    };
    result = esp_camera_af_init(sensor, &autofocus);
    if (result != ESP_OK) {
        ESP_LOGE(TAG, "OV5640 autofocus initialization failed: %s", esp_err_to_name(result));
    }
    return result;
}

static bool focus_before_capture(void) {
    sensor_t *sensor = esp_camera_sensor_get();
    if (sensor == NULL) {
        return false;
    }
    if (esp_camera_af_trigger(sensor) != ESP_OK) {
        return false;
    }
    esp_camera_af_status_t autofocus_status;
    return esp_camera_af_wait(sensor, 2000, &autofocus_status) == ESP_OK;
}

static void wifi_event_handler(
    void *argument,
    esp_event_base_t event_base,
    int32_t event_id,
    void *event_data
) {
    if (event_base == IP_EVENT && event_id == IP_EVENT_STA_GOT_IP) {
        xEventGroupSetBits(s_wifi_events, WIFI_CONNECTED_BIT);
    }
    if (event_base == WIFI_EVENT && event_id == WIFI_EVENT_STA_DISCONNECTED) {
        xEventGroupClearBits(s_wifi_events, WIFI_CONNECTED_BIT);
        esp_wifi_connect();
    }
}

static void start_wifi_provisioning_if_needed(void) {
    const wifi_prov_mgr_config_t config = {
        .scheme = wifi_prov_scheme_softap,
        .scheme_event_handler = WIFI_PROV_EVENT_HANDLER_NONE,
    };
    ESP_ERROR_CHECK(wifi_prov_mgr_init(config));
    bool provisioned = false;
    ESP_ERROR_CHECK(wifi_prov_mgr_is_provisioned(&provisioned));
    if (provisioned) {
        ESP_ERROR_CHECK(wifi_prov_mgr_deinit());
        ESP_ERROR_CHECK(esp_wifi_connect());
        return;
    }
    uint8_t mac[6];
    ESP_ERROR_CHECK(esp_read_mac(mac, ESP_MAC_WIFI_STA));
    char service_name[20];
    snprintf(service_name, sizeof(service_name), "EXPIRO_%02X%02X%02X", mac[3], mac[4], mac[5]);
    ESP_LOGI(TAG, "Provision Wi-Fi through SoftAP %s", service_name);
    ESP_ERROR_CHECK(wifi_prov_mgr_start_provisioning(
        WIFI_PROV_SECURITY_1,
        CONFIG_EXPIRO_PROVISIONING_POP,
        service_name,
        NULL
    ));
}

static void initialise_wifi(void) {
    ESP_ERROR_CHECK(esp_netif_init());
    ESP_ERROR_CHECK(esp_event_loop_create_default());
    s_wifi_events = xEventGroupCreate();
    esp_netif_create_default_wifi_sta();
    const wifi_init_config_t config = WIFI_INIT_CONFIG_DEFAULT();
    ESP_ERROR_CHECK(esp_wifi_init(&config));
    ESP_ERROR_CHECK(esp_event_handler_instance_register(
        WIFI_EVENT, ESP_EVENT_ANY_ID, &wifi_event_handler, NULL, NULL
    ));
    ESP_ERROR_CHECK(esp_event_handler_instance_register(
        IP_EVENT, IP_EVENT_STA_GOT_IP, &wifi_event_handler, NULL, NULL
    ));
    ESP_ERROR_CHECK(esp_wifi_set_mode(WIFI_MODE_STA));
    ESP_ERROR_CHECK(esp_wifi_start());
    start_wifi_provisioning_if_needed();
}

static esp_err_t post_jpeg_frame(const camera_fb_t *frame) {
    char url[256];
    char capture_id[48];
    snprintf(
        url,
        sizeof(url),
        "%s/v1/stations/%s/frames",
        CONFIG_EXPIRO_BACKEND_URL,
        CONFIG_EXPIRO_STATION_ID
    );
    snprintf(capture_id, sizeof(capture_id), "capture-%" PRIu32, esp_random());
    const esp_http_client_config_t config = {
        .url = url,
        .method = HTTP_METHOD_POST,
        .timeout_ms = 15000,
    };
    esp_http_client_handle_t client = esp_http_client_init(&config);
    esp_http_client_set_header(client, "Content-Type", "image/jpeg");
    esp_http_client_set_header(client, "X-Capture-Id", capture_id);
    esp_err_t result = esp_http_client_open(client, frame->len);
    int offset = 0;
    while (result == ESP_OK && offset < frame->len) {
        const int written = esp_http_client_write(
            client,
            (const char *)frame->buf + offset,
            frame->len - offset
        );
        if (written <= 0) {
            result = ESP_FAIL;
            break;
        }
        offset += written;
    }
    if (result == ESP_OK) {
        esp_http_client_fetch_headers(client);
        const int status_code = esp_http_client_get_status_code(client);
        result = status_code >= 200 && status_code < 300 ? ESP_OK : ESP_FAIL;
    }
    esp_http_client_close(client);
    esp_http_client_cleanup(client);
    return result;
}

void app_main(void) {
    esp_err_t nvs_result = nvs_flash_init();
    if (nvs_result == ESP_ERR_NVS_NO_FREE_PAGES || nvs_result == ESP_ERR_NVS_NEW_VERSION_FOUND) {
        ESP_ERROR_CHECK(nvs_flash_erase());
        nvs_result = nvs_flash_init();
    }
    ESP_ERROR_CHECK(nvs_result);
    initialise_ring_light();
    ESP_ERROR_CHECK(initialise_camera());
    initialise_wifi();

    for (;;) {
        xEventGroupWaitBits(s_wifi_events, WIFI_CONNECTED_BIT, pdFALSE, pdTRUE, portMAX_DELAY);
        set_ring_brightness(85);
        vTaskDelay(pdMS_TO_TICKS(180));
        focus_before_capture();
        camera_fb_t *frame = esp_camera_fb_get();
        if (frame == NULL) {
            ESP_LOGW(TAG, "Camera did not provide a JPEG frame");
        } else {
            const esp_err_t upload = post_jpeg_frame(frame);
            ESP_LOGI(TAG, "JPEG upload %s, %zu bytes", upload == ESP_OK ? "accepted" : "failed", frame->len);
            esp_camera_fb_return(frame);
        }
        set_ring_brightness(0);
        vTaskDelay(pdMS_TO_TICKS(CONFIG_EXPIRO_CAPTURE_INTERVAL_MS));
    }
}
