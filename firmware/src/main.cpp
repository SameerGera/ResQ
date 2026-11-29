#include <Arduino.h>
#include <WiFi.h>
#include <esp_random.h>
#include <esp_timer.h>
#include <esp_wifi.h>
#include "hardware_config.h"
#include "http_telemetry.h"
#include "optical.h"
#include "radar.h"

namespace {
RadarDriver radar;
OpticalDriver optical;
HttpTelemetry http;
Snapshot snapshot;
char bootId[33]{};
std::uint16_t sequence = 0;
std::uint32_t lastPublication = 0;
bool online = false;
const char* wifiStatus = config.radarReferenceProbeWithoutWifi ? "off" : "pending";
bool referenceStarted = false;
std::uint32_t serialStarted = 0;

bool validPassphrase() {
    std::size_t length = 0;
    for (const char* p = config.password; *p != '\0'; ++p) {
        if (static_cast<unsigned char>(*p) < 0x20 ||
            static_cast<unsigned char>(*p) > 0x7e || ++length > 63) return false;
    }
    return length >= 8;
}

bool startNetwork() {
    if (!validPassphrase()) {
        Serial.println("SoftAP disabled: configure a local WPA passphrase.");
        return false;
    }
    const IPAddress ip(192, 168, 4, 1), netmask(255, 255, 255, 0);
    wifi_config_t settings{};
    if (!WiFi.mode(WIFI_AP) || !WiFi.softAPConfig(ip, ip, netmask) ||
        !WiFi.softAP(kSsid, config.password, 1, false, 1) ||
        esp_wifi_get_config(WIFI_IF_AP, &settings) != ESP_OK ||
        settings.ap.max_connection != 1 ||
        (settings.ap.authmode != WIFI_AUTH_WPA2_PSK &&
         settings.ap.authmode != WIFI_AUTH_WPA3_PSK &&
         settings.ap.authmode != WIFI_AUTH_WPA2_WPA3_PSK) ||
        WiFi.softAPIP() != ip || !http.begin()) {
        WiFi.mode(WIFI_OFF);
        Serial.println("Protected SoftAP or HTTP initialization failed.");
        return false;
    }

    // The Wi-Fi radio is running, supplying entropy to the ESP32-C6 RNG.
    unsigned char random[16];
    esp_fill_random(random, sizeof random);
    constexpr char hex[] = "0123456789abcdef";
    for (unsigned i = 0; i < sizeof random; ++i) {
        bootId[2 * i] = hex[random[i] >> 4];
        bootId[2 * i + 1] = hex[random[i] & 15];
    }
    Serial.println("Probe AP ready: ResQsense-01, http://192.168.4.1/telemetry");
    return true;
}

std::uint64_t uptimeMs() {
    return static_cast<std::uint64_t>(esp_timer_get_time()) / 1000;
}
} // namespace

void setup() {
#if ARDUINO_USB_CDC_ON_BOOT && ARDUINO_USB_MODE
    if (kRadarDiagnostics) {
        Serial.setTxBufferSize(1024);
        Serial.setTxTimeoutMs(0);
    }
#endif
    Serial.begin(115200);
    serialStarted = millis();
    if (!kRadarReferenceStartup) {
        online = startNetwork();
        wifiStatus = online ? "ready" : "failed";
        radar.begin(uptimeMs());
    }
    optical.begin();
    Serial.println(config.radarWiringConfirmed ? "Radar enabled." : "Radar disabled pending wiring.");
    Serial.println(config.opticalWiringConfirmed ? "Optical enabled." : "Optical disabled pending wiring.");
    lastPublication = millis() - 1000u;
}

void loop() {
    const bool startReference = kRadarReferenceStartup && !referenceStarted &&
                                elapsed(millis(), serialStarted, 2000);
    if (startReference) {
        referenceStarted = true;
        radar.begin(uptimeMs());
    }
    const std::uint32_t now = millis();
    const auto uptime = uptimeMs();
    radar.poll(now, uptime, wifiStatus);
    if (startReference && !config.radarReferenceProbeWithoutWifi) {
        // Service the UART once before entering synchronous AP startup.
        online = startNetwork();
        wifiStatus = online ? "ready" : "failed";
        const auto resumed = millis();
        radar.resumeStartupAfterWifi(resumed, uptimeMs());
        radar.poll(resumed, uptimeMs(), wifiStatus);
    }
    optical.poll(now, uptime);
    const std::uint32_t publicationNow = millis();
    if (online && elapsed(publicationNow, lastPublication, 1000)) {
        lastPublication = publicationNow;
        const auto time = uptimeMs();
        if (encodeSnapshot(snapshot, bootId, sequence, time,
                           radar.reading(publicationNow), optical.reading(publicationNow, time))) {
            ++sequence;
        }
    }
    if (online) http.poll(millis(), snapshot);
    delay(1);
}
