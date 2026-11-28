#pragma once

inline constexpr HardwareConfig config = [] {
    HardwareConfig local{};
    // Confirm power, logic levels, and wiring before changing either flag.
    local.radarWiringConfirmed = false;
    local.opticalWiringConfirmed = false;
    local.password = "";  // Enter a unique 8–63 character ASCII passphrase locally.
    // Optional: override radarRx, radarTx, radarBaud, sda, and scl here.
    local.radarProtocol = RadarProtocol::binary;  // ascii or probe after wiring checks.
    local.radarOut = -1;  // Optional probe-only input, e.g. GPIO6 if free.
    // Provisional optical thresholds. Tune from bench evidence on the actual assembly.
    local.contactOnIr = 8000;
    local.contactOffIr = 6000;
    // Enable local.spo2 only with independently established coefficients and ratio bounds.
    return local;
}();
