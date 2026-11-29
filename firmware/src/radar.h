#pragma once

#include <Arduino.h>
#include "hardware_config.h"
#include "radar_ascii.h"
#include "radar_frame.h"
#include "radar_probe.h"
#include "radar_session.h"

class RadarDriver {
public:
    void begin(std::uint64_t uptime) {
        if (!config.radarWiringConfirmed) {
            current_.health = Health::unknown;
            stateReason_ = "wiring-disabled";
            logUartStart("disabled");
            return;
        }
        // The UART event task fills this buffer while synchronous SoftAP
        // startup blocks the Arduino loop. The observed ASCII rate is about
        // six short records per second; 4096 bytes covers a multi-second stall.
        constexpr std::size_t rxBufferSize = 4096;
        if (Serial1.setRxBufferSize(rxBufferSize) < rxBufferSize) {
            current_.health = Health::error;
            probeUart_ = ProbeUart::bufferRejected;
            stateReason_ = "rx-buffer-rejected";
            logUartStart("rx-buffer-rejected");
            return;
        }
        uartOpenedAt_ = millis();
        Serial1.begin(config.radarBaud, SERIAL_8N1, config.radarRx, config.radarTx);
        if (!Serial1) {
            current_.health = Health::error;
            probeUart_ = ProbeUart::startFailed;
            stateReason_ = "driver-start-failed";
            logUartStart("driver-start-failed");
            return;
        }
        enabled_ = true;
        probeUart_ = ProbeUart::ready;
        probe_.start(uptime);
        if ((config.radarProtocol == RadarProtocol::probe || config.radarReferenceAscii) &&
            config.radarOut >= 0) {
            pinMode(config.radarOut, kRadarReferenceStartup ? INPUT_PULLDOWN : INPUT);
        }
        logUartStart("ready");
        stateReason_ = "waiting-for-valid-record";
        started_ = millis();
        if (config.radarProtocol == RadarProtocol::ascii) session_.begin(started_);
    }

    void resumeStartupAfterWifi(std::uint32_t now, std::uint64_t uptime) {
        if (!enabled_) return;
        probe_.start(uptime);
        if (config.radarProtocol == RadarProtocol::ascii) {
            // UART has no per-byte timestamps. Treat the bytes already
            // queued after SoftAP startup as potentially as old as UART1.
            startupBytes_ = Serial1.available();
            session_.resume(now);
            if (session_.health() != Health::initializing) return;
        } else if (current_.health != Health::initializing) {
            return;
        }
        started_ = now;
    }

    void poll(std::uint32_t now, std::uint64_t uptime, const char* wifi) {
        constexpr bool probeMode = config.radarProtocol == RadarProtocol::probe;
        bool outHigh = false;
        const bool watchOut = enabled_ && config.radarOut >= 0 &&
                              (probeMode || config.radarReferenceAscii);
        if (watchOut) {
            outHigh = digitalRead(config.radarOut) == HIGH;
            if (kRadarDiagnostics) probe_.observeOut(outHigh, uptime);
        }
        const bool asciiMode = config.radarProtocol == RadarProtocol::ascii;
        if (!probeMode && !asciiMode && current_.health == Health::ok &&
            elapsed(now, lastFrame_, kRadarFreshMs)) {
            invalidate(Health::stale, "valid-record-expired");
            parser_.reset();
        }
        for (unsigned budget = 512; enabled_ && budget > 0 && Serial1.available() > 0; --budget) {
            const int next = Serial1.read();
            if (next < 0) break;
            const auto byte = static_cast<std::uint8_t>(next);
            if (probeMode) {
                probe_.observe(byte, uptime, parser_, ascii_);
                continue;
            }
            const bool starting = current_.health == Health::initializing;
            if (asciiMode) {
                const auto maxAgeMs = startupBytes_ > 0 ? now - uartOpenedAt_ : 0u;
                if (startupBytes_ > 0) --startupBytes_;
                session_.noteByte();
                const auto record = RadarProbe::readAscii(byte, uptime, ascii_);
                if (config.radarAsciiDiagnostics) probe_.observeAscii(byte, uptime, record);
                if (record.result == RadarAsciiParser::Result::invalid && !loggedReject_ &&
                    ascii_.rejectedLine()[0] != '\0') {
                    loggedReject_ = true;
                    Serial.printf("Radar rejected: [%s]\n", ascii_.rejectedLine());
                }
                if (session_.onAscii(record.result, record.distanceCm, now, outHigh, maxAgeMs)) {
                    Serial.println("Radar acquisition: valid ASCII record");
                }
                continue;
            }
            switch (parser_.push(byte, current_)) {
                case RadarFrameParser::Result::sample:
                    lastFrame_ = now;
                    episodes_.observe(current_.target, now, kRadarRearmMs);
                    current_.episode = episodes_.id();
                    if (starting) Serial.println("Radar startup: valid binary report");
                    break;
                case RadarFrameParser::Result::invalid:
                    invalidate(Health::error, "invalid-binary");
                    break;
                case RadarFrameParser::Result::incomplete:
                    break;
            }
        }
        if (asciiMode && !probeMode && enabled_) {
            if (const char* startup = session_.service(now, outHigh)) {
                Serial.printf("Radar startup: no-valid-record-in-2s (%s) uart_bytes=%u\n",
                              startup, session_.bytes());
            }
            stateReason_ = session_.reason();
        } else if (!probeMode && enabled_ && current_.health == Health::initializing &&
                   elapsed(now, started_, 2000)) {
            invalidate(Health::error, "no-valid-record-in-2s");
        }
        if (kRadarDiagnostics && probe_.due(uptime)) printDiagnostics(now, uptime, wifi);
    }

    Radar reading(std::uint32_t now) const {
        if (!enabled_ || config.radarProtocol == RadarProtocol::probe) {
            Radar out = current_;
            if (out.health != Health::error) out.health = Health::unknown;
            return out;
        }
        if (config.radarProtocol == RadarProtocol::ascii) return session_.reading(now);
        if (current_.health == Health::ok && elapsed(now, lastFrame_, kRadarFreshMs)) {
            Radar out;
            out.health = Health::stale;
            out.episode = episodes_.id();
            return out;
        }
        return current_;
    }

private:
    static void logUartStart(const char* outcome) {
        const char* mode = "binary";
        if (config.radarProtocol == RadarProtocol::ascii) mode = "ascii";
        if (config.radarProtocol == RadarProtocol::probe) mode = "probe";
        Serial.printf("Radar UART1: mode=%s rx=%d tx=%d baud=%lu 8N1 outcome=%s\n",
                      mode, config.radarRx, config.radarTx,
                      static_cast<unsigned long>(config.radarBaud), outcome);
    }

    void printDiagnostics(std::uint32_t now, std::uint64_t uptime, const char* wifi) const {
        const Radar live = reading(now);
        const Radar* operational =
            config.radarAsciiDiagnostics && config.radarProtocol == RadarProtocol::ascii
                ? &live : nullptr;
        const bool outConfigured = config.radarOut >= 0 &&
            (config.radarProtocol == RadarProtocol::probe || config.radarReferenceAscii);
        char line[RadarProbe::lineCapacity];
        const int length = probe_.format(line, sizeof line, uptime, probeUart_, outConfigured,
                                         operational, stateReason_, wifi);
        if (writeProbeLine(line, length)) {
            writeProbeLine(line, probe_.formatRaw(line, sizeof line, uptime, operational));
        }
    }

    static bool writeProbeLine(const char (&line)[RadarProbe::lineCapacity], int length) {
        if (length <= 0 || static_cast<std::size_t>(length) >= sizeof line ||
            Serial.availableForWrite() < length) return false;
        return Serial.write(reinterpret_cast<const std::uint8_t*>(line),
                            static_cast<std::size_t>(length)) == static_cast<std::size_t>(length);
    }

    void invalidate(Health health, const char* reason) {
        if (current_.health == Health::initializing) Serial.printf("Radar startup: %s\n", reason);
        episodes_.invalidate();
        current_ = Radar{};
        current_.health = health;
        stateReason_ = reason;
        current_.episode = episodes_.id();
    }

    RadarFrameParser parser_;
    RadarAsciiParser ascii_;
    RadarSession session_;
    RadarEpisodes episodes_;
    Radar current_;
    std::uint32_t started_ = 0;
    std::uint32_t lastFrame_ = 0;
    std::uint32_t uartOpenedAt_ = 0;
    int startupBytes_ = 0;
    bool enabled_ = false;
    bool loggedReject_ = false;
    ProbeUart probeUart_ = kRadarReferenceStartup ? ProbeUart::settling : ProbeUart::disabled;
    const char* stateReason_ = kRadarReferenceStartup ? "reference-settling" : "wiring-disabled";
    RadarProbe probe_;
};
