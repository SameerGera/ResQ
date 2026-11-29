#pragma once

#include "radar_frame.h"
#include <cstring>

class RadarAsciiParser {
public:
    enum class Result { incomplete, invalid, absence, distance };

    Result push(std::uint8_t byte, std::uint32_t now, int& centimeters) {
        // A gap may truncate a record, but does not supply a line boundary.
        if ((size_ != 0 || binaryPrefix_ != 0 || binaryBytesLeft_ != 0) &&
            elapsed(now, lastByte_, 100)) {
            discard_ = true;
            binaryPrefix_ = 0;
            binaryBytesLeft_ = 0;
        }
        lastByte_ = now;

        if (skipBinaryByte(byte)) {
            if (binaryPrefix_ == sizeof ld2410d::reportHeader) {
                size_ = 0;
                rejected_[0] = '\0';
                return Result::invalid;
            }
            return Result::incomplete;
        }

        if (byte == '\n') {
            const auto result = discard_ ? Result::invalid : finish(centimeters);
            if (result == Result::invalid) remember();
            size_ = 0;
            discard_ = false;
            return result;
        }
        if (discard_) return Result::incomplete;
        if (size_ == sizeof line_) {
            discard_ = true;
            return Result::incomplete;
        }
        line_[size_++] = static_cast<char>(byte);
        return Result::incomplete;
    }

private:
    bool skipBinaryByte(std::uint8_t byte) {
        // A newline inside a binary envelope is not an ASCII record boundary.
        // Resume at the end only when a valid length and footer agree.
        constexpr auto footerSize = ld2410d::reportFooterSize;
        if (binaryBytesLeft_ != 0) {
            if (binaryBytesLeft_ <= footerSize &&
                byte != ld2410d::reportFooter[footerSize - binaryBytesLeft_]) {
                binaryBoundaryValid_ = false;
            }
            --binaryBytesLeft_;
            if (binaryBytesLeft_ == 0 && binaryBoundaryValid_) discard_ = false;
            return true;
        }
        constexpr auto headerSize = sizeof ld2410d::reportHeader;
        if (binaryPrefix_ < headerSize) {
            if (byte == ld2410d::reportHeader[binaryPrefix_]) {
                ++binaryPrefix_;
                discard_ = true;
                return true;
            }
            if (binaryPrefix_ == 0) return false;
            // The mismatch still belongs to this rejected line. Let a
            // mismatching LF end it instead of consuming the delimiter.
            binaryPrefix_ = byte == ld2410d::reportHeader[0] ? 1 : 0;
            return binaryPrefix_ != 0;
        }
        if (binaryPrefix_ == headerSize) {
            binaryLengthLow_ = byte;
            ++binaryPrefix_;
            return true;
        }
        const auto length = binaryLengthLow_ | (static_cast<unsigned>(byte) << 8);
        binaryBoundaryValid_ = length >= 13 && length <= ld2410d::maxReportPayload;
        const auto payload = binaryBoundaryValid_ ? length : ld2410d::maxReportPayload;
        binaryBytesLeft_ = payload + footerSize;
        binaryPrefix_ = 0;
        return true;
    }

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

    void remember() {
        const auto n = size_ - (size_ != 0 && line_[size_ - 1] == '\r' ? 1 : 0);
        for (std::size_t i = 0; i < n; ++i) {
            const auto byte = static_cast<unsigned char>(line_[i]);
            rejected_[i] = byte >= 0x20 && byte <= 0x7e ? line_[i] : '?';
        }
        rejected_[n] = '\0';
    }

public:
    const char* rejectedLine() const { return rejected_; }

private:
    char line_[16]{};
    std::size_t size_ = 0;
    std::uint32_t lastByte_ = 0;
    bool discard_ = false;
    std::size_t binaryPrefix_ = 0;
    std::size_t binaryBytesLeft_ = 0;
    unsigned binaryLengthLow_ = 0;
    bool binaryBoundaryValid_ = false;
    char rejected_[17]{};
};

inline Radar asciiRadarReading(RadarAsciiParser::Result record, int distanceCm) {
    Radar out;
    if (record != RadarAsciiParser::Result::distance &&
        record != RadarAsciiParser::Result::absence) return out;
    if (record == RadarAsciiParser::Result::distance &&
        (distanceCm <= 0 || distanceCm > 65534)) return out;
    out.health = Health::ok;
    // A distance record carries generic presence only. Keep typed fields null.
    out.target = record == RadarAsciiParser::Result::absence ? Target::none : Target::unknown;
    if (record == RadarAsciiParser::Result::absence) {
        out.genericPresence = GenericPresence::absent;
    } else {
        out.genericPresence = GenericPresence::present;
        out.genericDistanceCm = distanceCm;
    }
    return out;
}
