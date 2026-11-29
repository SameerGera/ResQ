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
    bool radarGpio45StrapsConfirmed = false;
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
    bool radarReferenceProbe = false;  // Opt in only after confirming the GPIO6 pull-down is safe.
    bool radarReferenceProbeWithoutWifi = false;
    bool radarReferenceAscii = false;
    bool radarAsciiDiagnostics = false;
};

#if __has_include("local_config.h")
#include "local_config.h"
#else
inline constexpr HardwareConfig config{};
#endif

inline constexpr char kSsid[] = "ResQsense-01";
inline constexpr bool kRadarReferenceStartup = config.radarReferenceProbe || config.radarReferenceAscii;
inline constexpr bool kRadarDiagnostics =
    config.radarProtocol == RadarProtocol::probe || config.radarAsciiDiagnostics;
inline constexpr std::uint32_t kI2cClock = 400000;
inline constexpr std::uint32_t kRadarFreshMs = 350;
// Last positive ASCII distance remains publishable across the 1 Hz snapshot.
// Absence is not held for this long: silence is not verified absence.
inline constexpr std::uint32_t kRadarPresenceHoldMs = 2000;
inline constexpr std::uint32_t kRadarRearmMs = 2000;
inline constexpr std::uint32_t kOpticalFreshMs = 120;
inline constexpr std::uint32_t kOpticalPollMs = 5;
inline constexpr std::uint32_t kOpticalSamplesPerSecond = 100;

constexpr bool availableHeaderGpio(int pin) {
    // Exposed direct pins only. Leave console, USB, straps and expander bus alone.
    return (pin >= 0 && pin <= 3) || pin == 6 || pin == 7 ||
           pin == 14 || (pin >= 18 && pin <= 21);
}

constexpr bool validRadarPins(const HardwareConfig& hw) {
    const bool standardPair = availableHeaderGpio(hw.radarRx) && availableHeaderGpio(hw.radarTx);
    const bool confirmedStrapPair = hw.radarGpio45StrapsConfirmed &&
                                   hw.radarRx == 4 && hw.radarTx == 5;
    return (standardPair || confirmedStrapPair) &&
           hw.radarRx != hw.radarTx && hw.radarBaud > 0 &&
           (hw.radarOut == -1 ||
            (availableHeaderGpio(hw.radarOut) &&
             hw.radarOut != hw.radarRx && hw.radarOut != hw.radarTx));
}

static_assert(!config.radarWiringConfirmed || validRadarPins(config),
              "Choose distinct permitted SmartElex Pico radar pins and a positive baud. "
              "RX4/TX5 requires radarGpio45StrapsConfirmed.");
static_assert(!config.radarReferenceProbe ||
              (config.radarProtocol == RadarProtocol::probe && config.radarWiringConfirmed &&
               config.radarRx == 4 && config.radarTx == 5 && config.radarBaud == 115200 &&
               config.radarOut == 6 && !config.opticalWiringConfirmed),
              "The reference probe requires RX4/TX5, 115200 baud, OUT6 and optical disabled.");
static_assert(!config.radarReferenceProbeWithoutWifi || config.radarReferenceProbe,
              "Wi-Fi isolation is available only for the reference probe.");
static_assert(!config.radarReferenceAscii ||
              (config.radarProtocol == RadarProtocol::ascii && config.radarWiringConfirmed &&
               config.radarRx == 4 && config.radarTx == 5 && config.radarBaud == 115200 &&
               (config.radarOut == -1 || config.radarOut == 6) && !config.opticalWiringConfirmed),
              "Reference ASCII operation requires RX4/TX5, 115200 baud, optional OUT6 and optical disabled.");
static_assert(!config.radarAsciiDiagnostics || config.radarProtocol == RadarProtocol::ascii,
              "Operational ASCII diagnostics require ASCII mode.");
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
