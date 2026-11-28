#pragma once

#include "telemetry.h"
#include <cstring>

class RadarAsciiParser {
public:
    enum class Result { incomplete, invalid, absence, distance };

    Result push(std::uint8_t byte, std::uint32_t now, int& centimeters) {
        // A split UART record is ordinary. A long inter-byte gap is a
        // truncation: discard the remainder up to its line boundary.
        if (size_ != 0 && elapsed(now, lastByte_, 100)) discard_ = true;
        lastByte_ = now;

        if (byte == '\n') {
            const auto result = discard_ ? Result::invalid : finish(centimeters);
            size_ = 0;
            discard_ = false;
            return result;
        }
        if (discard_) return Result::incomplete;
        if (size_ == sizeof line_) {
            discard_ = true;
            return Result::invalid;
        }
        line_[size_++] = static_cast<char>(byte);
        return Result::incomplete;
    }

private:
    Result finish(int& centimeters) const {
        const auto length = size_ - (size_ != 0 && line_[size_ - 1] == '\r' ? 1 : 0);
        if (length == 0) return Result::incomplete;
        if (length == 3 && std::memcmp(line_, "OFF", 3) == 0) return Result::absence;
        constexpr char prefix[] = "distance:";
        constexpr auto prefixSize = sizeof prefix - 1;
        if (length <= prefixSize || length > prefixSize + 5 ||
            std::memcmp(line_, prefix, prefixSize) != 0) return Result::invalid;

        std::uint32_t value = 0;
        for (auto i = prefixSize; i < length; ++i) {
            if (line_[i] < '0' || line_[i] > '9') return Result::invalid;
            value = 10 * value + static_cast<unsigned>(line_[i] - '0');
        }
        if (value == 0 || value > 65534) return Result::invalid;
        centimeters = static_cast<int>(value);
        return Result::distance;
    }

    char line_[16]{};
    std::size_t size_ = 0;
    std::uint32_t lastByte_ = 0;
    bool discard_ = false;
};

inline Radar asciiRadarReading(RadarAsciiParser::Result record) {
    Radar out;
    if (record != RadarAsciiParser::Result::distance &&
        record != RadarAsciiParser::Result::absence) return out;
    out.health = Health::ok;
    // A distance record carries generic presence only. Keep typed fields null.
    out.target = record == RadarAsciiParser::Result::absence ? Target::none : Target::unknown;
    return out;
}
