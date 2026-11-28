#pragma once

#include <cmath>
#include <cstdint>

enum class RadarProtocol : std::uint8_t { binary, ascii, probe };

struct OpticalCalibration {
    bool enabled = false;
    float ratioMin = 0;
    float ratioMax = 0;
    float constant = 0;
    float linear = 0;
    float quadratic = 0;
};

struct HardwareConfig {
    bool radarWiringConfirmed = false;
    bool opticalWiringConfirmed = false;
    int radarRx = 18;
    int radarTx = 19;
    std::uint32_t radarBaud = 115200;
    int sda = 6;
    int scl = 7;
    const char* password = "";
    std::uint16_t contactOnIr = 8000;
    std::uint16_t contactOffIr = 6000;
    OpticalCalibration spo2{};
    RadarProtocol radarProtocol = RadarProtocol::binary;
    int radarOut = -1;  // Optional, electrically confirmed input for the probe.
};

#if __has_include("local_config.h")
#include "local_config.h"
#else
inline constexpr HardwareConfig config{};
#endif

inline constexpr char kSsid[] = "ResQsense-01";
inline constexpr std::uint32_t kI2cClock = 400000;
inline constexpr std::uint32_t kRadarFreshMs = 350;
inline constexpr std::uint32_t kRadarRearmMs = 2000;
inline constexpr std::uint32_t kOpticalFreshMs = 120;
inline constexpr std::uint32_t kOpticalPollMs = 5;
inline constexpr std::uint32_t kOpticalSamplesPerSecond = 100;

constexpr bool availableHeaderGpio(int pin) {
    // Exposed direct pins only. Leave console, USB, straps and expander bus alone.
    return (pin >= 0 && pin <= 3) || pin == 6 || pin == 7 ||
           pin == 14 || (pin >= 18 && pin <= 21);
}

static_assert(!config.radarWiringConfirmed ||
              (availableHeaderGpio(config.radarRx) &&
               availableHeaderGpio(config.radarTx) &&
               config.radarRx != config.radarTx && config.radarBaud > 0 &&
               (config.radarOut == -1 ||
                (availableHeaderGpio(config.radarOut) &&
                 config.radarOut != config.radarRx && config.radarOut != config.radarTx))),
              "Choose distinct, safe SmartElex Pico UART pins.");
static_assert(!config.opticalWiringConfirmed ||
              (availableHeaderGpio(config.sda) &&
               availableHeaderGpio(config.scl) && config.sda != config.scl &&
               config.contactOffIr > 0 && config.contactOnIr > config.contactOffIr &&
               config.contactOnIr < 65000),
              "Choose distinct, safe I2C pins and valid optical hysteresis.");
static_assert(!(config.radarWiringConfirmed && config.opticalWiringConfirmed) ||
              (config.radarRx != config.sda && config.radarRx != config.scl &&
               config.radarTx != config.sda && config.radarTx != config.scl &&
               config.radarOut != config.sda && config.radarOut != config.scl),
              "UART and I2C must not share GPIOs.");
