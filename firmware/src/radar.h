#pragma once

#include <Arduino.h>
#include "hardware_config.h"
#include "radar_ascii.h"
#include "radar_frame.h"

class RadarDriver {
public:
    void begin() {
        started_ = millis();
        if (!config.radarWiringConfirmed) return;
        const bool bufferReady = Serial1.setRxBufferSize(512) >= 512;
        if (!bufferReady) {
            current_.health = Health::error;
            return;
        }
        Serial1.begin(config.radarBaud, SERIAL_8N1, config.radarRx, config.radarTx);
        enabled_ = true;
        if (config.radarProtocol == RadarProtocol::probe) {
            if (config.radarOut >= 0) pinMode(config.radarOut, INPUT);
            started_ = millis();
        }
    }

    void poll(std::uint32_t now) {
        if (!enabled_) return;
        if (config.radarProtocol == RadarProtocol::probe) {
            pollProbe(now);
            return;
        }
        if (current_.health == Health::ok && elapsed(now, lastFrame_, kRadarFreshMs)) {
            invalidate(Health::stale);
            parser_.reset();
        } else if (current_.health == Health::initializing && elapsed(now, started_, 2000)) {
            invalidate(Health::error);
        }
        for (unsigned budget = 256; budget > 0 && Serial1.available() > 0; --budget) {
            const int byte = Serial1.read();
            if (byte < 0) break;
            if (config.radarProtocol == RadarProtocol::ascii) {
                int centimeters = 0;
                const auto result = ascii_.push(static_cast<std::uint8_t>(byte), now, centimeters);
                if (result == RadarAsciiParser::Result::invalid) {
                    invalidate(Health::error);
                } else if (result != RadarAsciiParser::Result::incomplete) {
                    current_ = asciiRadarReading(result);
                    lastFrame_ = now;
                }
                continue;
            }
            switch (parser_.push(static_cast<std::uint8_t>(byte), current_)) {
                case RadarFrameParser::Result::sample:
                    lastFrame_ = now;
                    episodes_.observe(current_.target, now, kRadarRearmMs);
                    current_.episode = episodes_.id();
                    break;
                case RadarFrameParser::Result::invalid:
                    invalidate(Health::error);
                    break;
                case RadarFrameParser::Result::incomplete:
                    break;
            }
        }
    }

    Radar reading(std::uint32_t now) const {
        if (!enabled_ || config.radarProtocol == RadarProtocol::probe) {
            Radar out = current_;
            if (out.health != Health::error) out.health = Health::unknown;
            return out;
        }
        if (current_.health == Health::ok && elapsed(now, lastFrame_, kRadarFreshMs)) {
            Radar out;
            out.health = Health::stale;
            out.episode = episodes_.id();
            return out;
        }
        return current_;
    }

private:
    void pollProbe(std::uint32_t now) {
        if (elapsed(now, started_, 10000)) {
            const char* out = config.radarOut < 0 ? "disabled" :
                outHigh_ && outLow_ ? "high+low" : outHigh_ ? "high" : outLow_ ? "low" : "unobserved";
            Serial1.end();
            enabled_ = false;
            Serial.printf("Radar probe 10s: bytes=%lu prefix_hex=%s binary=%lu "
                          "ascii_distance=%lu ascii_OFF=%lu last_cm=%d OUT=%s\n",
                          static_cast<unsigned long>(probeBytes_), firstBytesHex_,
                          static_cast<unsigned long>(binaryFrames_),
                          static_cast<unsigned long>(distanceLines_),
                          static_cast<unsigned long>(offLines_), lastDistance_, out);
            return;
        }
        if (config.radarOut >= 0) {
            if (digitalRead(config.radarOut) == HIGH) outHigh_ = true;
            else outLow_ = true;
        }
        for (unsigned budget = 256; budget > 0 && Serial1.available() > 0; --budget) {
            const int next = Serial1.read();
            if (next < 0) break;
            const auto byte = static_cast<std::uint8_t>(next);
            if (probeBytes_ < 16) {
                constexpr char hex[] = "0123456789ABCDEF";
                firstBytesHex_[2 * probeBytes_] = hex[byte >> 4];
                firstBytesHex_[2 * probeBytes_ + 1] = hex[byte & 15];
            }
            ++probeBytes_;
            Radar unused;
            if (parser_.push(byte, unused) == RadarFrameParser::Result::sample) ++binaryFrames_;
            const auto result = ascii_.push(byte, now, lastDistance_);
            if (result == RadarAsciiParser::Result::distance) ++distanceLines_;
            if (result == RadarAsciiParser::Result::absence) ++offLines_;
        }
    }

    void invalidate(Health health) {
        episodes_.invalidate();
        current_ = Radar{};
        current_.health = health;
        current_.episode = episodes_.id();
    }

    RadarFrameParser parser_;
    RadarAsciiParser ascii_;
    RadarEpisodes episodes_;
    Radar current_;
    std::uint32_t started_ = 0;
    std::uint32_t lastFrame_ = 0;
    bool enabled_ = false;
    std::uint32_t probeBytes_ = 0;
    std::uint32_t binaryFrames_ = 0;
    std::uint32_t distanceLines_ = 0;
    std::uint32_t offLines_ = 0;
    int lastDistance_ = -1;
    char firstBytesHex_[33]{};
    bool outHigh_ = false;
    bool outLow_ = false;
};
