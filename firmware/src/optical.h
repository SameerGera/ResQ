#pragma once

#include "pulse_signal.h"

class OpticalDriver {
public:
    void begin();
    void poll(std::uint32_t now, std::uint64_t uptimeMs);
    Optical reading(std::uint32_t now, std::uint64_t uptimeMs) const;

private:
    enum class Stage { disabled, retry, reset, acquiring };
    void fail(std::uint32_t now);
    void serviceFifo(std::uint32_t now, std::uint64_t uptimeMs);

    Stage stage_ = Stage::disabled;
    Health health_ = Health::unknown;
    PulseSignal signal_;
    bool busReady_ = false;
    std::uint32_t lastAction_ = 0;
    std::uint32_t lastSample_ = 0;
    std::uint32_t resetStarted_ = 0;
};
