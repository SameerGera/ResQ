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
    // Operational RX4/TX5 ASCII, after strap and OUT pull-down checks:
    // local.radarGpio45StrapsConfirmed = true;
    // local.radarWiringConfirmed = true;
    // local.radarRx = 4; local.radarTx = 5; local.radarBaud = 115200;
    // local.radarOut = 6; local.radarProtocol = RadarProtocol::ascii;
    // local.radarReferenceAscii = true; local.radarAsciiDiagnostics = true;
    // local.radarReferenceProbe = false; local.radarReferenceProbeWithoutWifi = false;
    // Provisional optical thresholds. Tune from bench evidence on the actual assembly.
    local.contactOnIr = 8000;
    local.contactOffIr = 6000;
    // Enable local.spo2 only with independently established coefficients and ratio bounds.
    return local;
}();
