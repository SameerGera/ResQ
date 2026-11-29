#pragma once

#include <cinttypes>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstdio>

enum class Health : std::uint8_t { initializing, ok, error, stale, unknown = 255 };
enum class Target : std::uint8_t { none, moving, stationary, both, unknown = 255 };
enum class GenericPresence { unknown, absent, present };
enum class Contact : std::uint8_t { none, candidate, confirmed, unknown = 255 };
enum class Measurement : std::uint8_t {
    noContact, candidate, acquiring, valid, poor, sensorError, unknown = 255
};

struct Radar {
    Health health = Health::initializing;
    Target target = Target::unknown;
    int movingCm = -1;
    int stationaryCm = -1;
    int movingEnergy = -1;
    int stationaryEnergy = -1;
    std::uint32_t episode = 0;
    GenericPresence genericPresence = GenericPresence::unknown;
    int genericDistanceCm = -1;
};

struct Optical {
    Health health = Health::initializing;
    Contact contact = Contact::unknown;
    Measurement status = Measurement::unknown;
    std::uint32_t episode = 0;
    std::uint16_t acquisitionSeconds = 0;
    float heartRate = 0;
    int spo2 = -1;
};

inline bool elapsed(std::uint32_t now, std::uint32_t since, std::uint32_t interval) {
    return static_cast<std::uint32_t>(now - since) >= interval;
}

class RadarEpisodes {
public:
    void observe(Target target, std::uint32_t now, std::uint32_t rearmMs,
                 GenericPresence genericPresence = GenericPresence::unknown) {
        if (target == Target::none) {
            if (!absence_) {
                absence_ = true;
                absenceSince_ = now;
            }
            if (elapsed(now, absenceSince_, rearmMs)) armed_ = true;
        } else {
            absence_ = false;
            if ((target != Target::unknown || genericPresence == GenericPresence::present) && armed_) {
                ++episode_;
                armed_ = false;
            }
        }
    }

    // Continue an absence interval that the last qualified record already
    // started. Silence after that record expires must use interruptAbsence.
    void advance(std::uint32_t now, std::uint32_t rearmMs) {
        if (absence_ && elapsed(now, absenceSince_, rearmMs)) armed_ = true;
    }

    void interruptAbsence() { absence_ = false; }

    void invalidate() { absence_ = false; }
    std::uint32_t id() const { return episode_; }

private:
    bool armed_ = true;
    bool absence_ = false;
    std::uint32_t absenceSince_ = 0;
    std::uint32_t episode_ = 0;
};

inline void intOrNull(char (&out)[12], int value, int max) {
    if (value >= 0 && value <= max) std::snprintf(out, sizeof out, "%d", value);
    else std::snprintf(out, sizeof out, "null");
}

inline constexpr std::size_t kSnapshotCapacity = 768;
static_assert(kSnapshotCapacity < 16384, "Snapshot exceeds the app body limit.");

struct Snapshot {
    char body[kSnapshotCapacity]{};
    std::size_t length = 0;
};

inline bool encodeSnapshot(Snapshot& destination, const char* bootId,
                           std::uint16_t sequence, std::uint64_t uptimeMs,
                           const Radar& radar, const Optical& optical) {
    const auto target = radar.health == Health::ok ? radar.target : Target::unknown;
    const bool moving = target == Target::moving || target == Target::both;
    const bool stationary = target == Target::stationary || target == Target::both;
    const bool valid = optical.health == Health::ok &&
        optical.contact == Contact::confirmed && optical.status == Measurement::valid;
    char movingCm[12], stillCm[12], movingEnergy[12], stillEnergy[12], spo2[12];
    char bpm[12] = "null";
    char generic[64]{};
    if (radar.health == Health::ok) {
        if (radar.genericPresence == GenericPresence::present && target == Target::unknown &&
            radar.genericDistanceCm > 0 && radar.genericDistanceCm <= 65534) {
            std::snprintf(generic, sizeof generic, ",\"genericPresence\":true,\"genericDistanceCm\":%d",
                          radar.genericDistanceCm);
        } else if (radar.genericPresence == GenericPresence::absent && target == Target::none) {
            std::snprintf(generic, sizeof generic, ",\"genericPresence\":false,\"genericDistanceCm\":null");
        }
    }
    intOrNull(movingCm, moving ? radar.movingCm : -1, 65534);
    intOrNull(stillCm, stationary ? radar.stationaryCm : -1, 65534);
    intOrNull(movingEnergy, moving ? radar.movingEnergy : -1, 100);
    intOrNull(stillEnergy, stationary ? radar.stationaryEnergy : -1, 100);
    intOrNull(spo2, valid ? optical.spo2 : -1, 100);
    if (valid && std::isfinite(optical.heartRate) &&
        optical.heartRate > 0 && optical.heartRate <= 6553.4f) {
        const auto tenths = static_cast<unsigned>(optical.heartRate * 10 + 0.5f);
        if (tenths > 0) std::snprintf(bpm, sizeof bpm, "%u.%u", tenths / 10, tenths % 10);
    }

    // bootId is generated as 32 lowercase hexadecimal characters.
    const int n = std::snprintf(destination.body, sizeof destination.body,
        "{\"protocolVersion\":1,\"sequence\":%u,\"uptimeMs\":%" PRIu64
        ",\"bootId\":\"%s\",\"firmwareMajor\":0,\"firmwareMinor\":1,\"firmwarePatch\":0,"
        "\"radar\":{\"health\":%u,\"target\":%u,\"movingDistanceCm\":%s,"
        "\"stationaryDistanceCm\":%s,\"movingEnergy\":%s,\"stationaryEnergy\":%s,"
        "\"detectionEpisode\":%" PRIu32 "%s},"
        "\"optical\":{\"health\":%u,\"contact\":%u,\"status\":%u,\"heartRateBpm\":%s,"
        "\"spo2Percent\":%s,\"contactEpisode\":%" PRIu32 ",\"acquisitionDurationSeconds\":%u}}",
        unsigned(sequence), uptimeMs, bootId, unsigned(radar.health), unsigned(target),
        movingCm, stillCm, movingEnergy, stillEnergy, radar.episode, generic,
        unsigned(optical.health), unsigned(optical.contact), unsigned(optical.status),
        bpm, spo2, optical.episode, unsigned(optical.acquisitionSeconds));
    destination.length = n > 0 && static_cast<std::size_t>(n) < sizeof destination.body
        ? static_cast<std::size_t>(n) : 0;
    return destination.length != 0;
}
