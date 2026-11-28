#include "optical.h"
#include <Wire.h>

namespace {
constexpr std::uint8_t kAddress = 0x57;
constexpr std::uint8_t kStatus = 0x00;
constexpr std::uint8_t kWritePointer = 0x02;
constexpr std::uint8_t kFifoData = 0x05;
constexpr std::uint8_t kMode = 0x06;
constexpr std::uint8_t kSpo2 = 0x07;
constexpr std::uint8_t kLed = 0x09;
constexpr std::uint8_t kPartId = 0xff;
constexpr unsigned kMaxBatch = 6;

bool get(std::uint8_t reg, std::uint8_t* dst, std::size_t count) {
    Wire.beginTransmission(kAddress);
    Wire.write(reg);
    if (Wire.endTransmission(false) != 0) return false;
    const auto received = Wire.requestFrom(kAddress, count, true);
    if (received != count) return false;
    for (std::size_t i = 0; i < count; ++i) {
        const int byte = Wire.read();
        if (byte < 0) return false;
        dst[i] = static_cast<std::uint8_t>(byte);
    }
    return true;
}

bool put(std::uint8_t reg, std::uint8_t value) {
    Wire.beginTransmission(kAddress);
    Wire.write(reg);
    Wire.write(value);
    return Wire.endTransmission() == 0;
}

bool clearFifo() {
    Wire.beginTransmission(kAddress);
    Wire.write(kWritePointer);
    for (unsigned i = 0; i < 3; ++i) Wire.write(std::uint8_t{0});
    return Wire.endTransmission() == 0;
}
} // namespace

void OpticalDriver::begin() {
    if (!config.opticalWiringConfirmed) return;
    stage_ = Stage::retry;
    health_ = Health::initializing;
    lastAction_ = millis() - 1000u;
}

void OpticalDriver::fail(std::uint32_t now) {
    signal_.resetContact();
    health_ = Health::error;
    stage_ = Stage::retry;
    lastAction_ = now;
}

void OpticalDriver::poll(std::uint32_t now, std::uint64_t uptimeMs) {
    if (stage_ == Stage::disabled) return;
    if (!elapsed(now, lastAction_, stage_ == Stage::retry ? 1000u : kOpticalPollMs)) return;
    lastAction_ = now;
    if (stage_ == Stage::retry) {
        if (!busReady_) {
            Wire.setTimeOut(4);
            busReady_ = Wire.begin(config.sda, config.scl, kI2cClock);
        }
        std::uint8_t id = 0;
        if (!busReady_ || !get(kPartId, &id, 1) || id != 0x11 || !put(kMode, 0x40)) {
            fail(now);
            return;
        }
        stage_ = Stage::reset;
        resetStarted_ = now;
        return;
    }
    if (stage_ == Stage::reset) {
        std::uint8_t status = 0, mode = 0;
        if (!get(kMode, &mode, 1) || elapsed(now, resetStarted_, 100)) {
            fail(now);
            return;
        }
        if ((mode & 0x40) != 0) return;
        // High-resolution, 100 samples/s, 1600 us, both emitters at nominal 14.2 mA.
        if (!get(kStatus, &status, 1) || !clearFifo() || !put(kSpo2, 0x47) ||
            !put(kLed, 0x44) || !put(kMode, 0x03)) {
            fail(now);
            return;
        }
        lastSample_ = now;
        health_ = Health::initializing;
        stage_ = Stage::acquiring;
        return;
    }
    serviceFifo(now, uptimeMs);
}

void OpticalDriver::serviceFifo(std::uint32_t now, std::uint64_t uptimeMs) {
    std::uint8_t registers[5]{};
    if (!get(kStatus, registers, sizeof registers) || (registers[0] & 0x01) != 0) {
        fail(now);
        return;
    }
    const unsigned count = (unsigned(registers[2]) + 16 - registers[4]) & 0x0f;
    if ((registers[0] & 0x80) != 0 || (registers[3] & 0x0f) != 0 || count > kMaxBatch) {
        signal_.resetContact();
        health_ = Health::stale;
        if (!clearFifo()) fail(now);
        return;
    }
    if (count == 0) {
        if (elapsed(now, lastSample_, 500)) fail(now);
        return;
    }
    std::uint8_t data[4 * kMaxBatch]{};
    if (!get(kFifoData, data, count * 4)) {
        fail(now);
        return;
    }
    if (elapsed(now, lastSample_, kOpticalFreshMs)) signal_.resetContact();
    lastSample_ = now;
    health_ = Health::ok;
    for (unsigned i = 0; i < count; ++i) {
        const auto* p = data + 4 * i;
        const auto ir = static_cast<std::uint16_t>((p[0] << 8) | p[1]);
        const auto red = static_cast<std::uint16_t>((p[2] << 8) | p[3]);
        const unsigned age = (count - i - 1) * (1000 / kOpticalSamplesPerSecond);
        signal_.ingest(ir, red, uptimeMs >= age ? uptimeMs - age : 0);
    }
}

Optical OpticalDriver::reading(std::uint32_t now, std::uint64_t uptimeMs) const {
    if (health_ == Health::ok && !elapsed(now, lastSample_, kOpticalFreshMs)) {
        return signal_.reading(uptimeMs);
    }
    Optical out;
    out.health = health_ == Health::ok ? Health::stale : health_;
    out.episode = signal_.episode();
    if (out.health == Health::error) out.status = Measurement::sensorError;
    return out;
}
