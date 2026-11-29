#pragma once

#include "hardware_config.h"
#include "radar_ascii.h"

// Host-testable operational ASCII health. UART I/O stays in RadarDriver.
class RadarSession {
public:
    void begin(std::uint32_t now) {
        *this = RadarSession{};
        active_ = true;
        started_ = now;
        current_.health = Health::initializing;
        reason_ = "waiting-for-valid-record";
    }

    void resume(std::uint32_t now) {
        if (active_ && current_.health == Health::initializing) started_ = now;
    }

    void noteByte() { if (active_) ++bytes_; }

    Health health() const { return current_.health; }
    const char* reason() const { return reason_; }
    std::uint32_t bytes() const { return bytes_; }

    // Rejections never establish presence, absence, or measurement freshness.
    bool onAscii(RadarAsciiParser::Result result, int centimeters, std::uint32_t now,
                 bool outHigh = false, std::uint32_t maxAgeMs = 0) {
        if (!active_) return false;
        using Result = RadarAsciiParser::Result;
        if (result == Result::invalid) {
            rejectedSinceRecord_ = true;
            return false;
        }
        const auto next = asciiRadarReading(result, centimeters);
        if (next.health != Health::ok) return false;
        if (maxAgeMs >= freshnessLimit(next)) {
            expiredDuringStartup_ = true;
            return false;
        }
        if (next.genericPresence == GenericPresence::absent && outHigh) {
            // Check GPIO before the OFF record can advance rearming.
            expire("out-high-without-distance");
            return false;
        }
        // A late OFF does not inherit an absence interval that already went stale.
        if (next.genericPresence == GenericPresence::absent &&
            current_.health == Health::ok &&
            current_.genericPresence == GenericPresence::absent &&
            elapsed(now, lastRecord_, kRadarFreshMs)) {
            episodes_.interruptAbsence();
        }
        current_ = next;
        lastRecord_ = now - maxAgeMs;
        episodes_.observe(current_.target, now, kRadarRearmMs, current_.genericPresence);
        current_.episode = episodes_.id();
        reason_ = "valid-ascii-record";
        rejectedSinceRecord_ = false;
        const bool first = !sawValid_;
        sawValid_ = true;
        return first;
    }

    const char* service(std::uint32_t now, bool outHigh) {
        if (!active_) return nullptr;
        if (outHigh && publishingAbsence(now)) {
            expire("out-high-without-distance");
            return nullptr;
        }
        if (current_.health == Health::ok && !recordFresh(now)) {
            expire(rejectedSinceRecord_ ? "valid-record-expired-after-rejections"
                                        : "valid-record-expired");
            return nullptr;
        }
        if (publishingAbsence(now)) {
            episodes_.advance(now, kRadarRearmMs);
            current_.episode = episodes_.id();
        }
        if (!startupLatched_ && current_.health == Health::initializing &&
            elapsed(now, started_, kRadarRearmMs)) {
            startupLatched_ = true;
            if (bytes_ == 0) reason_ = "no-uart-bytes";
            else if (expiredDuringStartup_) reason_ = "buffered-record-expired";
            else if (rejectedSinceRecord_) reason_ = "parser-rejected-input";
            else reason_ = "no-complete-record";
            current_ = Radar{};
            current_.health = Health::unknown;
            current_.episode = episodes_.id();
            return reason_;
        }
        return nullptr;
    }

    Radar reading(std::uint32_t now) const {
        if (!active_) return {};
        if (current_.health == Health::ok && !recordFresh(now)) {
            Radar out;
            out.health = Health::stale;
            out.episode = episodes_.id();
            return out;
        }
        return current_;
    }

    std::uint32_t episode() const { return episodes_.id(); }

private:
    static std::uint32_t freshnessLimit(const Radar& reading) {
        return reading.genericPresence == GenericPresence::present
            ? kRadarPresenceHoldMs : kRadarFreshMs;
    }

    bool recordFresh(std::uint32_t now) const {
        return !elapsed(now, lastRecord_, freshnessLimit(current_));
    }

    bool publishingAbsence(std::uint32_t now) const {
        return current_.health == Health::ok &&
               current_.genericPresence == GenericPresence::absent &&
               !elapsed(now, lastRecord_, kRadarFreshMs);
    }

    void expire(const char* reason) {
        episodes_.interruptAbsence();
        current_ = Radar{};
        current_.health = Health::stale;
        current_.episode = episodes_.id();
        reason_ = reason;
    }

    RadarEpisodes episodes_{};
    Radar current_{};
    const char* reason_ = "inactive";
    std::uint32_t started_ = 0;
    std::uint32_t lastRecord_ = 0;
    std::uint32_t bytes_ = 0;
    bool rejectedSinceRecord_ = false;
    bool expiredDuringStartup_ = false;
    bool active_ = false;
    bool startupLatched_ = false;
    bool sawValid_ = false;
};
