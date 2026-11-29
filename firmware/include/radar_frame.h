#pragma once

#include "telemetry.h"
#include <cstring>

namespace ld2410d {
inline constexpr std::uint8_t reportHeader[] = {0xf4, 0xf3, 0xf2, 0xf1};
inline constexpr std::uint8_t reportFooter[] = {0xf8, 0xf7, 0xf6, 0xf5};
inline constexpr std::size_t reportFooterSize = sizeof reportFooter;
inline constexpr std::size_t maxReportPayload = 35;
}

class RadarFrameParser {
public:
    enum class Result { incomplete, invalid, sample };

    void reset() { size_ = 0; }

    Result push(std::uint8_t byte, Radar& out) {
        bytes_[size_++] = byte;
        bool invalid = false;
        while (size_ != 0) {
            const auto prefix = size_ < sizeof header_ ? size_ : sizeof header_;
            if (std::memcmp(bytes_, header_, prefix) != 0) {
                discard(1);
                continue;
            }
            if (size_ < kPrefixSize) break;
            const auto length = le16(bytes_ + sizeof header_);
            const bool basic = length == kBasicLength;
            if (!basic && (length < kMinEngineeringLength || length > kMaxEngineeringLength)) {
                invalid = true;
                discard(1);
                continue;
            }
            if (size_ < kPrefixSize + 2) break;
            const auto* data = bytes_ + kPrefixSize;
            if (data[0] != (basic ? 2 : 1) || data[1] != 0xaa ||
                (!basic && size_ >= kPrefixSize + kGateFieldsEnd &&
                 !validEngineeringLength(data, length))) {
                invalid = true;
                discard(1);
                continue;
            }
            const auto frameSize = kPrefixSize + length + sizeof trailer_;
            if (size_ < frameSize) break;
            if (data[2] <= 3 && data[length - 2] == 0x55 && data[length - 1] == 0 &&
                std::memcmp(data + length, trailer_, sizeof trailer_) == 0) {
                out.health = Health::ok;
                out.target = static_cast<Target>(data[2]);
                const bool moving = (data[2] & 1) != 0;
                const bool still = (data[2] & 2) != 0;
                out.movingCm = moving ? distance(le16(data + 3)) : -1;
                out.movingEnergy = moving && data[5] <= 100 ? data[5] : -1;
                out.stationaryCm = still ? distance(le16(data + 6)) : -1;
                out.stationaryEnergy = still && data[8] <= 100 ? data[8] : -1;
                discard(frameSize);
                return Result::sample;
            }
            invalid = true;
            discard(1);
        }
        return invalid ? Result::invalid : Result::incomplete;
    }

private:
    static bool validEngineeringLength(const std::uint8_t* data, std::size_t length) {
        // Preserve full-width reports. Short reports must contain both arrays
        // through their respective maximum gate (Hi-Link Table 12).
        if (length == kMaxEngineeringLength) return true;
        const auto movingGate = data[kGateFieldsEnd - 2];
        const auto stationaryGate = data[kGateFieldsEnd - 1];
        return movingGate >= kMinGate && movingGate <= kMaxGate &&
               stationaryGate >= kMinGate && stationaryGate <= kMaxGate &&
               length == kEngineeringOverhead + movingGate + stationaryGate;
    }

    static std::uint16_t le16(const std::uint8_t* p) {
        return static_cast<std::uint16_t>(p[0] | (p[1] << 8));
    }
    static int distance(std::uint16_t cm) { return cm > 0 && cm < 65535 ? cm : -1; }

    void discard(std::size_t count) {
        size_ -= count;
        std::memmove(bytes_, bytes_ + count, size_);
    }

    static constexpr auto& header_ = ld2410d::reportHeader;
    static constexpr auto& trailer_ = ld2410d::reportFooter;
    static constexpr std::size_t kPrefixSize = sizeof header_ + 2;
    static constexpr std::size_t kBasicLength = 13;
    static constexpr std::size_t kGateFieldsEnd = 13;
    static constexpr std::size_t kMinGate = 2;
    static constexpr std::size_t kMaxGate = 8;
    // Basic payload plus two maxima, two gate-zero entries, light and OUT.
    static constexpr std::size_t kEngineeringOverhead = kBasicLength + 6;
    static constexpr std::size_t kMinEngineeringLength = kEngineeringOverhead + 2 * kMinGate;
    static constexpr std::size_t kMaxEngineeringLength = ld2410d::maxReportPayload;
    static_assert(kMaxEngineeringLength == kEngineeringOverhead + 2 * kMaxGate);
    std::uint8_t bytes_[kPrefixSize + kMaxEngineeringLength + sizeof trailer_]{};
    std::size_t size_ = 0;
};
