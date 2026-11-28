#pragma once

#include "telemetry.h"
#include <cstring>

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
            if (size_ < 6) break;
            const auto length = le16(bytes_ + 4);
            if (length != 13 && length != 35) {
                invalid = true;
                discard(1);
                continue;
            }
            if (size_ < 6u + length + sizeof trailer_) break;
            const auto* data = bytes_ + 6;
            if (data[0] == (length == 13 ? 2 : 1) && data[1] == 0xaa &&
                data[2] <= 3 && data[length - 2] == 0x55 && data[length - 1] == 0 &&
                std::memcmp(data + length, trailer_, sizeof trailer_) == 0) {
                out.health = Health::ok;
                out.target = static_cast<Target>(data[2]);
                const bool moving = (data[2] & 1) != 0;
                const bool still = (data[2] & 2) != 0;
                out.movingCm = moving ? distance(le16(data + 3)) : -1;
                out.movingEnergy = moving && data[5] <= 100 ? data[5] : -1;
                out.stationaryCm = still ? distance(le16(data + 6)) : -1;
                out.stationaryEnergy = still && data[8] <= 100 ? data[8] : -1;
                discard(6u + length + sizeof trailer_);
                return Result::sample;
            }
            invalid = true;
            discard(1);
        }
        return invalid ? Result::invalid : Result::incomplete;
    }

private:
    static std::uint16_t le16(const std::uint8_t* p) {
        return static_cast<std::uint16_t>(p[0] | (p[1] << 8));
    }
    static int distance(std::uint16_t cm) { return cm > 0 && cm < 65535 ? cm : -1; }

    void discard(std::size_t count) {
        size_ -= count;
        std::memmove(bytes_, bytes_ + count, size_);
    }

    static constexpr std::uint8_t header_[] = {0xf4, 0xf3, 0xf2, 0xf1};
    static constexpr std::uint8_t trailer_[] = {0xf8, 0xf7, 0xf6, 0xf5};
    std::uint8_t bytes_[6 + 35 + sizeof trailer_]{};
    std::size_t size_ = 0;
};
