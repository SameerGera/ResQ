#pragma once

#include "hardware_config.h"
#include "radar_ascii.h"
#include "radar_frame.h"

enum class ProbeUart { disabled, settling, bufferRejected, startFailed, ready };

class RadarProbe {
public:
    static constexpr std::size_t lineCapacity = 512;

    struct AsciiRecord {
        RadarAsciiParser::Result result;
        int distanceCm;
    };

    static AsciiRecord readAscii(std::uint8_t byte, std::uint64_t uptime,
                                 RadarAsciiParser& parser) {
        int distanceCm = 0;
        const auto result = parser.push(byte, static_cast<std::uint32_t>(uptime), distanceCm);
        return {result, distanceCm};
    }

    void start(std::uint64_t uptime) { started_ = uptime; }

    void observeOut(bool high, std::uint64_t uptime) {
        if (!outSeen_ || high != outHigh_) {
            if (outSeen_) ++outTransitions_;
            outSeen_ = true;
            outHigh_ = high;
            outSince_ = uptime;
        }
        if (uptime - outSince_ >= (high ? 2000u : 5000u)) {
            outPresenceKnown_ = true;
            outPresent_ = high;
        }
    }

    void observe(std::uint8_t byte, std::uint64_t uptime, RadarFrameParser& binaryParser,
                 RadarAsciiParser& asciiParser) {
        observeAscii(byte, uptime, readAscii(byte, uptime, asciiParser));
        Radar unused;
        const auto binary = binaryParser.push(byte, unused);
        if (binary == RadarFrameParser::Result::sample) {
            ++binary_;
            lastValid_ = uptime;
        }
        rejected_ += binary == RadarFrameParser::Result::invalid;
    }

    void observeAscii(std::uint8_t byte, std::uint64_t uptime, AsciiRecord record) {
        if (bytes_ < 16) {
            constexpr char hex[] = "0123456789ABCDEF";
            sample_[2 * bytes_] = hex[byte >> 4];
            sample_[2 * bytes_ + 1] = hex[byte & 15];
        }
        ++bytes_;
        lastByte_ = uptime;
        captureRaw(byte);

        using Result = RadarAsciiParser::Result;
        rejected_ += record.result == Result::invalid;
        if (record.result == Result::distance) {
            ++asciiDistance_;
            lastValid_ = uptime;
            lastDistance_ = record.distanceCm;
            distanceAt_ = uptime;
        } else if (record.result == Result::absence) {
            ++asciiOff_;
            lastValid_ = uptime;
        }
    }

    const char* missingRecordReason() const {
        if (bytes_ == 0) return "no-uart-bytes";
        return rejected_ != 0 ? "parser-rejected-input" : "no-complete-record";
    }

    bool due(std::uint64_t uptime) {
        if (uptime - lastSummary_ < 1000) return false;
        lastSummary_ = uptime;
        return true;
    }

    int format(char* line, std::size_t capacity, std::uint64_t uptime,
               ProbeUart uart, bool outConfigured, const Radar* live = nullptr,
               const char* liveReason = nullptr, const char* wifi = "unreported") const {
        const auto ascii = asciiDistance_ + asciiOff_;
        const bool valid = binary_ != 0 || ascii != 0;
        char byteAge[21], validAge[21];
        formatAge(byteAge, bytes_ != 0, uptime - lastByte_);
        formatAge(validAge, valid, uptime - lastValid_);
        const auto status = live ? Status{healthLabel(live->health), liveReason ? liveReason : "unreported"}
                                 : diagnose(uptime, uart, valid);
        const char* out = !outConfigured ? "disabled" : !outSeen_ ? "unobserved" :
                          outHigh_ ? "high" : "low";
        char outAge[21];
        formatAge(outAge, outSeen_, uptime - outSince_);
        return std::snprintf(line, capacity,
            "Radar %s uptime_ms=%" PRIu64 " mode=%s profile=%s wifi=%s uart=%s rx=%d tx=%d baud=%lu"
            " bytes=%" PRIu64 " binary=%" PRIu64 " ascii=%" PRIu64
            " distance_records=%" PRIu64 " off_records=%" PRIu64
            " malformed_candidates=%" PRIu64 " byte_age_ms=%s valid_age_ms=%s"
            " health=%s reason=%s hex=%s OUT=%s out_run_ms=%s out_transitions=%" PRIu64
            " out_presence=%s\n",
            live ? "acquisition" : "probe", uptime, live ? "ascii" : "probe",
            kRadarReferenceStartup ? "reference" : "standard", wifi,
            uartLabel(uart), config.radarRx, config.radarTx,
            static_cast<unsigned long>(config.radarBaud), bytes_, binary_, ascii,
            asciiDistance_, asciiOff_,
            rejected_, byteAge, validAge, status.health, status.reason,
            bytes_ != 0 ? sample_ : "-", out, outAge, outTransitions_,
            !outPresenceKnown_ ? "unconfirmed" : outPresent_ ? "confirmed" : "released");
    }

    int formatRaw(char* line, std::size_t capacity, std::uint64_t uptime,
                  const Radar* live = nullptr) const {
        if (live) {
            const bool present = live->health == Health::ok &&
                                 live->genericPresence == GenericPresence::present;
            const bool absent = live->health == Health::ok &&
                                live->genericPresence == GenericPresence::absent;
            char distance[12] = "-";
            if (present) std::snprintf(distance, sizeof distance, "%d", live->genericDistanceCm);
            return std::snprintf(line, capacity,
                "Radar raw generic_presence=%s generic_distance_cm=%s episode=%" PRIu32
                " line=[%s]%s error_line=[%s]%s error_lines=%" PRIu64 "\n",
                present ? "true" : absent ? "false" : "unknown", distance, live->episode,
                lastLine_[0] ? lastLine_ : "-", lastLineTruncated_ ? " (truncated)" : "",
                lastError_[0] ? lastError_ : "-", lastErrorTruncated_ ? " (truncated)" : "", errorLines_);
        }
        char distance[12] = "-";
        if (lastDistance_ > 0 && uptime - distanceAt_ < 2000) {
            std::snprintf(distance, sizeof distance, "%d", lastDistance_);
        }
        return std::snprintf(line, capacity,
            "Radar raw ascii_distance_cm=%s line=[%s]%s error_line=[%s]%s error_lines=%" PRIu64 "\n",
            distance, lastLine_[0] ? lastLine_ : "-", lastLineTruncated_ ? " (truncated)" : "",
            lastError_[0] ? lastError_ : "-", lastErrorTruncated_ ? " (truncated)" : "", errorLines_);
    }

private:
    struct Status { const char* health; const char* reason; };

    static const char* healthLabel(Health health) {
        switch (health) {
            case Health::initializing: return "initializing";
            case Health::ok: return "ok";
            case Health::error: return "error";
            case Health::stale: return "stale";
            case Health::unknown: return "unknown";
        }
        return "unknown";
    }

    static const char* uartLabel(ProbeUart uart) {
        switch (uart) {
            case ProbeUart::disabled: return "disabled";
            case ProbeUart::settling: return "settling";
            case ProbeUart::bufferRejected: return "rx-buffer-rejected";
            case ProbeUart::startFailed: return "driver-start-failed";
            case ProbeUart::ready: return "ready";
        }
        return "unknown";
    }

    Status diagnose(std::uint64_t uptime, ProbeUart uart, bool valid) const {
        if (uart == ProbeUart::disabled) return {"unknown", "wiring-disabled"};
        if (uart == ProbeUart::settling) return {"initializing", "reference-settling"};
        if (uart != ProbeUart::ready) return {"error", uartLabel(uart)};
        if (valid) {
            if (uptime - lastValid_ >= kRadarFreshMs) return {"stale", "valid-record-expired"};
            return {"ok", "valid-record"};
        }
        if (uptime - started_ < 2000) return {"initializing", "waiting-for-valid-record"};
        if (bytes_ == 0) return {"error", "no-uart-bytes"};
        return {"error", rejected_ != 0 ? "parser-rejected-input" : "no-valid-record"};
    }

    static void formatAge(char (&out)[21], bool seen, std::uint64_t age) {
        if (seen) std::snprintf(out, sizeof out, "%" PRIu64, age);
        else std::snprintf(out, sizeof out, "never");
    }

    void captureRaw(std::uint8_t byte) {
        if (byte == '\n') {
            if (!rawInvalid_ && rawSize_ != 0) {
                raw_[rawSize_] = '\0';
                std::memcpy(lastLine_, raw_, rawSize_ + 1);
                lastLineTruncated_ = rawTruncated_;
                if (std::strncmp(raw_, "Error:", 6) == 0) {
                    std::memcpy(lastError_, raw_, rawSize_ + 1);
                    lastErrorTruncated_ = rawTruncated_;
                    ++errorLines_;
                }
            }
            rawSize_ = 0;
            rawCr_ = rawInvalid_ = rawTruncated_ = false;
        } else if (!rawInvalid_) {
            if (rawCr_ || (byte != '\r' && (byte < 0x20 || byte > 0x7e))) rawInvalid_ = true;
            else if (byte == '\r') rawCr_ = true;
            else if (rawSize_ + 1 < sizeof raw_) raw_[rawSize_++] = static_cast<char>(byte);
            else rawTruncated_ = true;
        }
    }

    std::uint64_t started_ = 0;
    std::uint64_t lastSummary_ = 0;
    std::uint64_t lastByte_ = 0;
    std::uint64_t lastValid_ = 0;
    std::uint64_t bytes_ = 0;
    std::uint64_t binary_ = 0;
    std::uint64_t asciiDistance_ = 0;
    std::uint64_t asciiOff_ = 0;
    std::uint64_t rejected_ = 0;
    std::uint64_t distanceAt_ = 0;
    std::uint64_t outSince_ = 0;
    std::uint64_t outTransitions_ = 0;
    std::uint64_t errorLines_ = 0;
    int lastDistance_ = 0;
    bool outSeen_ = false;
    bool outHigh_ = false;
    bool outPresenceKnown_ = false;
    bool outPresent_ = false;
    char sample_[33]{};
    std::size_t rawSize_ = 0;
    char raw_[97]{}, lastLine_[97]{}, lastError_[97]{};
    bool rawCr_ = false, rawInvalid_ = false, rawTruncated_ = false;
    bool lastLineTruncated_ = false, lastErrorTruncated_ = false;
};
