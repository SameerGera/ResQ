#include <cassert>
#include <cstring>
#include "hardware_config.h"
#include "pulse_signal.h"
#include "radar_ascii.h"
#include "radar_frame.h"
#include "radar_probe.h"
#include "radar_session.h"

static_assert([] {
    HardwareConfig hw{};
    if (!validRadarPins(hw)) return false;
    hw.radarRx = 4;
    hw.radarTx = 5;
    if (validRadarPins(hw)) return false;
    hw.radarGpio45StrapsConfirmed = true;
    if (!validRadarPins(hw)) return false;
    hw.radarBaud = 0;
    if (validRadarPins(hw)) return false;
    hw.radarBaud = 115200;
    hw.radarOut = 4;
    if (validRadarPins(hw)) return false;
    hw.radarOut = -1;
    hw.radarTx = 12;  // USB.
    if (validRadarPins(hw)) return false;
    hw.radarTx = 24;  // Flash.
    if (validRadarPins(hw)) return false;
    hw.radarRx = 5;
    hw.radarTx = 4;
    if (validRadarPins(hw)) return false;
    hw.radarRx = 18;
    hw.radarTx = 18;
    return !validRadarPins(hw) && !availableHeaderGpio(4) && !availableHeaderGpio(5);
}(), "Radar strap exception must apply only to the confirmed RX4/TX5 pairing.");

void testRadarFrames() {
    RadarFrameParser parser;
    Radar out;
    const std::uint8_t normal[] = {
        0xf4, 0xf3, 0xf2, 0xf1, 13, 0,
        2, 0xaa, 3, 142, 0, 40, 215, 0, 55, 0, 0, 0x55, 0,
        0xf8, 0xf7, 0xf6, 0xf5
    };
    parser.push(0x21, out);
    for (std::size_t i = 0; i + 1 < sizeof normal; ++i) {
        assert(parser.push(normal[i], out) != RadarFrameParser::Result::sample);
    }
    assert(parser.push(normal[sizeof normal - 1], out) == RadarFrameParser::Result::sample);
    assert(out.target == Target::both && out.movingCm == 142 && out.stationaryCm == 215);
    assert(out.movingEnergy == 40 && out.stationaryEnergy == 55);

    for (std::size_t i = 0; i + 1 < sizeof normal; ++i) parser.push(normal[i], out);
    assert(parser.push(0, out) == RadarFrameParser::Result::invalid);
    auto result = RadarFrameParser::Result::incomplete;
    for (auto byte : normal) result = parser.push(byte, out);
    assert(result == RadarFrameParser::Result::sample);
}

void testLd2410dReports() {
    using Result = RadarFrameParser::Result;
    RadarFrameParser parser;
    Radar out;
    unsigned samples = 0;
    unsigned rejected = 0;
    const auto feed = [&](const auto& bytes) {
        for (auto byte : bytes) {
            const auto result = parser.push(byte, out);
            if (result == Result::sample) ++samples;
            if (result == Result::invalid) ++rejected;
        }
    };

    // Hi-Link HLK-LD2410D Serial Communication Protocol v1.01, §1.3.2.
    // Published examples, not records captured from this probe.
    const std::uint8_t basic[] = {
        0xf4, 0xf3, 0xf2, 0xf1, 0x0d, 0x00,
        0x02, 0xaa, 0x02, 0x51, 0x00, 0x00, 0x00, 0x00, 0x3b, 0x00, 0x00, 0x55, 0x00,
        0xf8, 0xf7, 0xf6, 0xf5
    };
    const std::uint8_t engineering[] = {
        0xf4, 0xf3, 0xf2, 0xf1, 0x23, 0x00,
        0x01, 0xaa, 0x03, 0x1e, 0x00, 0x3c, 0x00, 0x00, 0x39, 0x00, 0x00,
        0x08, 0x08, 0x3c, 0x22, 0x05, 0x03, 0x03, 0x04, 0x03, 0x06, 0x05,
        0x00, 0x00, 0x39, 0x10, 0x13, 0x06, 0x06, 0x08, 0x04, 0xff, 0x01, 0x55, 0x00,
        0xf8, 0xf7, 0xf6, 0xf5
    };
    feed(basic);
    assert(samples == 1 && rejected == 0);
    assert(out.health == Health::ok && out.target == Target::stationary);
    // The published basic example's 81 cm is in the moving slot.
    assert(out.movingCm == -1 && out.movingEnergy == -1);
    assert(out.stationaryCm == -1 && out.stationaryEnergy == 59);
    feed(engineering);
    assert(samples == 2 && rejected == 0);
    assert(out.target == Target::both && out.movingCm == 30 && out.movingEnergy == 60);
    assert(out.stationaryCm == -1 && out.stationaryEnergy == 57);

    // Synthetic Table 12 report: three moving gates and four stationary gates.
    const std::uint8_t shortEngineering[] = {
        0xf4, 0xf3, 0xf2, 0xf1, 24, 0,
        1, 0xaa, 3, 100, 0, 40, 200, 0, 55, 0, 0,
        2, 3, 40, 10, 0, 55, 15, 5, 0, 0xff, 1, 0x55, 0,
        0xf8, 0xf7, 0xf6, 0xf5
    };
    feed(shortEngineering);
    assert(samples == 3 && rejected == 0);
    assert(out.target == Target::both && out.movingCm == 100 && out.stationaryCm == 200);

    std::uint8_t wrongGates[sizeof shortEngineering];
    std::memcpy(wrongGates, shortEngineering, sizeof wrongGates);
    wrongGates[18] = 8;
    feed(wrongGates);
    assert(samples == 3 && rejected == 1);

    // An impossible long-frame prefix must not hold the next basic frame.
    const std::uint8_t wrongType[] = {0xf4, 0xf3, 0xf2, 0xf1, 35, 0, 2, 0xaa};
    feed(wrongType);
    feed(basic);
    assert(samples == 4 && rejected == 2);
}

void testRadarAscii() {
    RadarAsciiParser parser;
    using Result = RadarAsciiParser::Result;
    int centimeters = -1;
    const auto feed = [&](const char* bytes, std::uint32_t now) {
        auto result = Result::incomplete;
        for (; *bytes != '\0'; ++bytes) result = parser.push(*bytes, now, centimeters);
        return result;
    };
    assert(feed("distance:35\r", 0) == Result::incomplete && centimeters == -1);
    assert(feed("\n", 1) == Result::distance && centimeters == 35);
    assert(feed("OFF\n", 1) == Result::absence);
    assert(feed("distance:65534\n", 1) == Result::distance && centimeters == 65534);
    assert(feed("distance:65535\n", 1) == Result::invalid);
    assert(feed("distance:0\n", 1) == Result::invalid);
    assert(feed("distance:-5\n", 1) == Result::invalid);
    assert(feed("distance:3\r5\n", 1) == Result::invalid);
    assert(feed("distance:0000000000000OFF\n", 1) == Result::invalid);
    assert(feed("distance:3", 10) == Result::incomplete);
    assert(feed("5\n", 200) == Result::invalid);
    assert(feed("distance:36\n", 201) == Result::distance && centimeters == 36);
    assert(feed("OF", 0xfffffff0u) == Result::incomplete);
    assert(feed("F\r\n", 0x20u) == Result::absence);

    // Synthetic engineering envelope with text-like bytes in its gate data.
    std::uint8_t binary[45] = {0xf4, 0xf3, 0xf2, 0xf1, 35, 0, 1, 0xaa};
    binary[17] = 8;
    binary[18] = 8;
    const char embeddedText[] = "\nOFF\ndistance:35\n";
    std::memcpy(binary + 19, embeddedText, sizeof embeddedText - 1);
    binary[39] = 0x55;
    binary[41] = 0xf8;
    binary[42] = 0xf7;
    binary[43] = 0xf6;
    binary[44] = 0xf5;
    unsigned rejected = 0;
    // A false start immediately before the real header must still shield
    // text-like bytes inside the real binary envelope.
    assert(parser.push(binary[0], 0x21u, centimeters) == Result::incomplete);
    for (auto byte : binary) {
        const auto result = parser.push(byte, 0x21u, centimeters);
        assert(result != Result::absence && result != Result::distance);
        if (result == Result::invalid) ++rejected;
    }
    assert(rejected == 1);
    assert(feed("distance:36\n", 0x22u) == Result::distance && centimeters == 36);
    for (std::size_t i = 0; i < 10; ++i) parser.push(binary[i], 0x23u, centimeters);
    assert(feed("OFF\n", 0x90u) == Result::invalid);
    assert(feed("OFF\n", 0x91u) == Result::absence);

    // A broken binary prefix must not replace the ASCII line boundary.
    assert(feed("junk\xf4" "xOFF\n", 0x92u) == Result::invalid);
    assert(feed("\xf4\n", 0x92u) == Result::invalid);
    assert(feed("OFF\n", 0x92u) == Result::absence);
    binary[44] = 0;
    for (const auto byte : binary) {
        const auto result = parser.push(byte, 0x93u, centimeters);
        assert(result != Result::absence && result != Result::distance);
    }
    assert(feed("OFF\n", 0x93u) == Result::invalid);
    assert(feed("distance:35\n", 0x93u) == Result::distance && centimeters == 35);
    assert(feed("distance:", 0xfffffff0u) == Result::incomplete);
    assert(feed("35\n", 0xfffffff0u + 99u) == Result::distance && centimeters == 35);
    assert(feed("distance:", 0xfffffff0u) == Result::incomplete);
    assert(feed("35\n", 0xfffffff0u + 100u) == Result::invalid);

    // 159 cm is a human-captured measurement. Remaining timings are synthetic.
    auto generic = asciiRadarReading(Result::distance, 159);
    assert(generic.health == Health::ok && generic.target == Target::unknown);
    assert(generic.movingCm == -1 && generic.stationaryCm == -1);
    assert(generic.movingEnergy == -1 && generic.stationaryEnergy == -1 && generic.episode == 0);
    assert(generic.genericPresence == GenericPresence::present && generic.genericDistanceCm == 159);
    const auto absent = asciiRadarReading(Result::absence, 0);
    assert(absent.target == Target::none && absent.genericPresence == GenericPresence::absent);
    assert(asciiRadarReading(Result::invalid, 1).health != Health::ok);
    assert(asciiRadarReading(Result::distance, 0).health != Health::ok);
    Snapshot payload;
    assert(encodeSnapshot(payload, "00112233445566778899aabbccddeeff", 1, 1000, generic, Optical{}));
    assert(std::strstr(payload.body, "\"health\":1,\"target\":255,\"movingDistanceCm\":null,"
                      "\"stationaryDistanceCm\":null,\"movingEnergy\":null,\"stationaryEnergy\":null"));
    assert(std::strstr(payload.body, "\"genericPresence\":true,\"genericDistanceCm\":159"));
    assert(std::strstr(payload.body, "\"optical\":{\"health\":0"));
    assert(encodeSnapshot(payload, "boot", 2, 2000, absent, Optical{}));
    assert(std::strstr(payload.body, "\"genericPresence\":false,\"genericDistanceCm\":null"));
    generic.health = Health::stale;
    assert(encodeSnapshot(payload, "boot", 3, 3000, generic, Optical{}));
    assert(!std::strstr(payload.body, "genericDistanceCm"));
    assert(encodeSnapshot(payload, "boot", 4, 4000, Radar{}, Optical{}));
    assert(!std::strstr(payload.body, "genericPresence"));  // Probe/unavailable output.
}

void testRadarProbe() {
    RadarProbe probe;
    RadarFrameParser binary;
    RadarAsciiParser ascii;
    char line[RadarProbe::lineCapacity];
    const auto format = [&](std::uint64_t time, ProbeUart uart = ProbeUart::ready) {
        const int length = probe.format(line, sizeof line, time, uart, false);
        assert(length > 0 && static_cast<std::size_t>(length) < sizeof line);
    };

    assert(!probe.due(999) && probe.due(1000) && !probe.due(1001));
    format(1000);
    assert(std::strstr(line, "health=initializing"));
    assert(probe.due(10000) && probe.due(11000));
    format(11000);
    assert(std::strstr(line, "bytes=0 binary=0 ascii=0 distance_records=0 off_records=0 malformed_candidates=0"));
    assert(std::strstr(line, "byte_age_ms=never valid_age_ms=never health=error reason=no-uart-bytes hex=-"));
    format(11000, ProbeUart::startFailed);
    assert(std::strstr(line, "uart=driver-start-failed"));
    format(11000, ProbeUart::bufferRejected);
    assert(std::strstr(line, "uart=rx-buffer-rejected"));
    format(11000, ProbeUart::disabled);
    assert(std::strstr(line, "health=unknown reason=wiring-disabled"));

    const auto feed = [&](const char* text, std::uint64_t time) {
        for (; *text != 0; ++text) probe.observe(*text, time, binary, ascii);
    };
    feed("bad\n", 11020);
    format(11030);
    assert(std::strstr(line, "malformed_candidates=1 byte_age_ms=10 valid_age_ms=never"));
    assert(std::strstr(line, "reason=parser-rejected-input"));
    feed("OFF\n", 11040);
    format(11100);
    assert(std::strstr(line, "bytes=8 binary=0 ascii=1"));
    assert(std::strstr(line, "valid_age_ms=60 health=ok reason=valid-record hex=6261640A4F46460A"));
    format(11040 + kRadarFreshMs);
    assert(std::strstr(line, "health=stale reason=valid-record-expired"));
    const std::uint8_t basic[] = {
        0xf4, 0xf3, 0xf2, 0xf1, 13, 0,
        2, 0xaa, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x55, 0,
        0xf8, 0xf7, 0xf6, 0xf5
    };
    for (auto byte : basic) probe.observe(byte, 12000, binary, ascii);
    format(12001);
    assert(std::strstr(line, "bytes=31 binary=1 ascii=1"));
    assert(std::strstr(line, "valid_age_ms=1 health=ok"));
    assert(std::strstr(line, "hex=6261640A4F46460AF4F3F2F10D0002AA OUT=disabled"));
}

void testReferenceProbe() {
    RadarProbe probe;
    RadarFrameParser binary;
    RadarAsciiParser ascii;
    char line[RadarProbe::lineCapacity];
    const auto feed = [&](const char* text, std::uint64_t time) {
        for (; *text; ++text) probe.observe(static_cast<std::uint8_t>(*text), time, binary, ascii);
    };
    probe.format(line, sizeof line, 1000, ProbeUart::settling, true);
    assert(std::strstr(line, "health=initializing reason=reference-settling"));
    probe.start(2000);
    probe.format(line, sizeof line, 3999, ProbeUart::ready, true);
    assert(std::strstr(line, "reason=waiting-for-valid-record"));

    feed("Error: synthetic example\r", 4000);
    probe.formatRaw(line, sizeof line, 4000);
    assert(std::strstr(line, "error_line=[-] error_lines=0"));
    feed("\n", 4001);
    feed("distance:42\n", 4002);
    probe.formatRaw(line, sizeof line, 6001);
    assert(std::strstr(line, "ascii_distance_cm=42 line=[distance:42]"));
    assert(std::strstr(line, "error_line=[Error: synthetic example] error_lines=1"));
    feed("\033[31mError: ignored\n", 6002);
    probe.formatRaw(line, sizeof line, 6002);
    assert(std::strstr(line, "ascii_distance_cm=- line=[distance:42]"));
    assert(std::strstr(line, "error_lines=1"));
    feed("Error:", 6003);
    for (unsigned i = 0; i < 100; ++i) probe.observe('x', 6003, binary, ascii);
    feed("\n", 6003);
    probe.formatRaw(line, sizeof line, 6003);
    assert(std::strstr(line, "] (truncated) error_lines=2"));

    probe.observeOut(true, 7000);
    probe.observeOut(true, 8999);
    probe.format(line, sizeof line, 8999, ProbeUart::ready, true);
    assert(std::strstr(line, "OUT=high out_run_ms=1999 out_transitions=0 out_presence=unconfirmed"));
    probe.observeOut(true, 9000);
    probe.observeOut(false, 9001);
    probe.observeOut(false, 14000);
    probe.format(line, sizeof line, 14000, ProbeUart::ready, true);
    assert(std::strstr(line, "OUT=low out_run_ms=4999 out_transitions=1 out_presence=confirmed"));
    probe.observeOut(false, 14001);
    probe.format(line, sizeof line, 14001, ProbeUart::ready, true);
    assert(std::strstr(line, "OUT=low out_run_ms=5000 out_transitions=1 out_presence=released"));
}

void testOperationalAsciiDiagnostics() {
    RadarProbe diagnostics;
    RadarAsciiParser parser;
    using Result = RadarAsciiParser::Result;
    diagnostics.start(2000);
    diagnostics.start(3900);  // Resume the initial wait after synchronous AP startup.
    char line[RadarProbe::lineCapacity];
    diagnostics.format(line, sizeof line, 4000, ProbeUart::ready, true);
    assert(std::strstr(line, "reason=waiting-for-valid-record"));
    assert(std::strcmp(diagnostics.missingRecordReason(), "no-uart-bytes") == 0);
    const auto feed = [&](const char* text, std::uint64_t uptime) {
        RadarProbe::AsciiRecord record{Result::incomplete, 0};
        for (; *text; ++text) {
            const auto byte = static_cast<std::uint8_t>(*text);
            record = RadarProbe::readAscii(byte, uptime, parser);
            diagnostics.observeAscii(byte, uptime, record);
        }
        return record;
    };
    assert(feed("Error: bench", 4000).result == Result::incomplete);
    assert(std::strcmp(diagnostics.missingRecordReason(), "no-complete-record") == 0);
    assert(feed("\n", 4001).result == Result::invalid);
    assert(std::strcmp(diagnostics.missingRecordReason(), "parser-rejected-input") == 0);
    const auto record = feed("distance:159\n", 4100);
    assert(record.result == Result::distance && record.distanceCm == 159);
    auto live = asciiRadarReading(record.result, record.distanceCm);
    live.episode = 1;
    diagnostics.observeOut(true, 4100);
    const auto length = diagnostics.format(line, sizeof line, 4120, ProbeUart::ready,
                                           true, &live, "valid-ascii-record", "ready");
    assert(length > 0 && static_cast<std::size_t>(length) < sizeof line);
    assert(std::strstr(line, "mode=ascii"));
    assert(std::strstr(line, "wifi=ready uart=ready"));
    assert(std::strstr(line, "binary=0 ascii=1 distance_records=1 off_records=0 malformed_candidates=1"));
    assert(std::strstr(line, "valid_age_ms=20 health=ok"));
    assert(std::strstr(line, "OUT=high"));
    diagnostics.formatRaw(line, sizeof line, 4120, &live);
    assert(std::strstr(line, "generic_presence=true generic_distance_cm=159 episode=1"));
    assert(std::strstr(line, "error_line=[Error: bench]"));
    live.health = Health::stale;
    diagnostics.formatRaw(line, sizeof line, 4450, &live);
    assert(std::strstr(line, "generic_presence=unknown generic_distance_cm=- episode=1"));
}

void testAsciiSession() {
    RadarSession session;
    RadarAsciiParser parser;
    session.begin(0);
    assert(session.service(1999, false) == nullptr);
    assert(session.health() == Health::initializing);
    const char* startup = session.service(2000, false);
    assert(startup != nullptr && std::strcmp(startup, "no-uart-bytes") == 0);
    assert(session.health() == Health::unknown);
    assert(session.reading(2000).genericPresence == GenericPresence::unknown);

    auto feed = [&](RadarSession& target, const char* text, std::uint32_t now) {
        RadarAsciiParser::Result result = RadarAsciiParser::Result::incomplete;
        int cm = 0;
        for (; *text; ++text) {
            target.noteByte();
            result = parser.push(static_cast<std::uint8_t>(*text), now, cm);
        }
        return target.onAscii(result, cm, now);
    };
    assert(feed(session, "distance:159\n", 2500));
    const auto present = session.reading(2500 + kRadarPresenceHoldMs - 1);
    assert(present.health == Health::ok && present.genericPresence == GenericPresence::present);
    assert(present.genericDistanceCm == 159 && present.target == Target::unknown);
    assert(present.episode == 1);
    assert(session.reading(2500 + kRadarPresenceHoldMs).health == Health::stale);

    session.begin(0);
    parser = RadarAsciiParser{};
    assert(!feed(session, "Error: flash\n", 10));
    assert(session.health() == Health::initializing);
    assert(feed(session, "distance:46\n", 20));
    assert(session.reading(20).genericDistanceCm == 46);

    session.begin(0);
    parser = RadarAsciiParser{};
    for (int i = 0; i < 10; ++i) {
        assert(!feed(session, "distance:0\n", 30));
    }
    assert(session.health() == Health::initializing);
    assert(feed(session, "distance:40\n", 40));
    for (int i = 0; i < 10; ++i) {
        assert(!feed(session, "distance:0\n", 50));
    }
    assert(session.reading(50).health == Health::ok);
    assert(session.reading(50).genericDistanceCm == 40);
    const auto expiresAt = 40 + kRadarPresenceHoldMs;
    assert(session.reading(expiresAt - 1).health == Health::ok);
    session.service(expiresAt, false);
    assert(session.reading(expiresAt).health == Health::stale);
    assert(session.reading(expiresAt).genericPresence == GenericPresence::unknown);
    assert(std::strcmp(session.reason(), "valid-record-expired-after-rejections") == 0);
    assert(!feed(session, "distance:42\n", expiresAt + 1));
    assert(session.reading(expiresAt + 1).genericDistanceCm == 42);
    assert(session.episode() == 1);

    session.begin(0);
    parser = RadarAsciiParser{};
    assert(feed(session, "distance:60\n", 0));
    assert(session.episode() == 1);
    assert(!feed(session, "OFF\n", 100));
    assert(!feed(session, "OFF\n", 300));
    assert(session.service(3000, false) == nullptr);
    assert(session.reading(3000).health == Health::stale);
    assert(session.reading(3000).genericPresence == GenericPresence::unknown);
    assert(!feed(session, "distance:48\n", 3100));
    assert(session.episode() == 1);

    session.begin(0);
    parser = RadarAsciiParser{};
    assert(feed(session, "distance:43\n", 0));
    for (std::uint32_t now = 200; now <= 2200; now += 200) {
        assert(!feed(session, "OFF\n", now));
        session.service(now, false);
    }
    assert(!feed(session, "distance:35\n", 2400));
    assert(session.episode() == 2);

    session.begin(0);
    parser = RadarAsciiParser{};
    assert(feed(session, "distance:40\n", 0));
    for (std::uint32_t now = 200; now <= 2000; now += 200) {
        assert(!feed(session, "OFF\n", now));
    }
    session.service(2200, false);
    assert(!feed(session, "distance:35\n", 2300));
    assert(session.episode() == 2);
    session.begin(0);
    parser = RadarAsciiParser{};
    assert(feed(session, "distance:40\n", 0));
    assert(!feed(session, "OFF\n", 100));
    assert(!feed(session, "OFF\n", 2100));
    assert(!feed(session, "distance:35\n", 2200));
    assert(session.episode() == 1);
    session.begin(0);
    parser = RadarAsciiParser{};
    assert(feed(session, "OFF\n", 0));
    session.service(200, true);
    assert(session.health() == Health::stale);
    assert(std::strcmp(session.reason(), "out-high-without-distance") == 0);
    assert(session.reading(200).genericPresence == GenericPresence::unknown);
    assert(!feed(session, "distance:146\n", 250));
    assert(session.reading(250).genericPresence == GenericPresence::present);

    // A contradictory OFF at the deadline must not arm a new episode,
    // including when a genuine distance immediately follows in the same drain.
    session.begin(0);
    assert(session.onAscii(RadarAsciiParser::Result::distance, 159, 0));
    for (std::uint32_t now = 200; now < 2200; now += 200) {
        session.onAscii(RadarAsciiParser::Result::absence, 0, now);
        session.service(now, false);
    }
    session.onAscii(RadarAsciiParser::Result::absence, 0, 2200, true);
    assert(session.reading(2200).genericPresence == GenericPresence::unknown);
    session.onAscii(RadarAsciiParser::Result::distance, 146, 2200, true);
    assert(session.reading(2200).genericDistanceCm == 146);
    assert(session.episode() == 1);

    session.begin(0xffffff00u);
    session.resume(0xffffff80u);
    assert(session.service(0xffffff80u + 1999u, false) == nullptr);
    assert(session.health() == Health::initializing);
    assert(session.service(0xffffff80u + 2000u, false) != nullptr);
    assert(session.health() == Health::unknown);

    // Buffered records keep the conservative age already spent in SoftAP startup.
    session.begin(0xffffff80u);
    session.resume(400);
    session.noteByte();
    assert(!session.onAscii(RadarAsciiParser::Result::absence, 0, 400, false, 528));
    assert(session.reading(400).genericPresence == GenericPresence::unknown);
    assert(session.onAscii(RadarAsciiParser::Result::distance, 159, 400, false, 528));
    assert(session.reading(1871).genericDistanceCm == 159);
    assert(session.reading(1872).health == Health::stale);

    session.begin(0);
    session.resume(2000);
    session.noteByte();
    assert(!session.onAscii(RadarAsciiParser::Result::distance, 159, 2000, false, 2000));
    assert(std::strcmp(session.service(4000, false), "buffered-record-expired") == 0);
    assert(session.onAscii(RadarAsciiParser::Result::absence, 0, 4100));
    assert(session.reading(4100).genericPresence == GenericPresence::absent);

    session.begin(0);
    session.noteByte();
    startup = session.service(2000, false);
    assert(startup != nullptr && std::strcmp(startup, "no-complete-record") == 0);
    session.begin(0);
    session.noteByte();
    session.onAscii(RadarAsciiParser::Result::invalid, 0, 10);
    startup = session.service(2000, false);
    assert(startup != nullptr && std::strcmp(startup, "parser-rejected-input") == 0);
    assert(session.health() == Health::unknown);

    parser = RadarAsciiParser{};
    int cm = 0;
    const char torn[] = "distance:1";
    for (const char* p = torn; *p; ++p) parser.push(*p, 1000, cm);
    auto result = RadarAsciiParser::Result::incomplete;
    for (const char* p = "distance:42\n"; *p; ++p) result = parser.push(*p, 1100, cm);
    assert(result == RadarAsciiParser::Result::invalid);
    result = RadarAsciiParser::Result::incomplete;
    for (const char* p = "distance:42\n"; *p; ++p) result = parser.push(*p, 1101, cm);
    assert(result == RadarAsciiParser::Result::distance && cm == 42);
    parser.push(0xef, 1200, cm);
    assert(parser.push('\n', 1200, cm) == RadarAsciiParser::Result::invalid);
    result = RadarAsciiParser::Result::incomplete;
    for (const char* p = "distance:159\n"; *p; ++p) result = parser.push(*p, 1200, cm);
    assert(result == RadarAsciiParser::Result::distance && cm == 159);
}

void testRadarRearm() {
    RadarEpisodes episodes;
    episodes.observe(Target::moving, 0, kRadarRearmMs);
    episodes.observe(Target::stationary, 300, kRadarRearmMs);
    assert(episodes.id() == 1);
    episodes.observe(Target::none, 1000, kRadarRearmMs);
    episodes.invalidate();
    episodes.observe(Target::none, 3500, kRadarRearmMs);
    episodes.observe(Target::moving, 4000, kRadarRearmMs);
    assert(episodes.id() == 1);
    episodes.observe(Target::none, 0xffffff80u, kRadarRearmMs);
    episodes.observe(Target::none, 0xffffff80u + 2000u, kRadarRearmMs);
    episodes.observe(Target::moving, 0xffffff80u + 2100u, kRadarRearmMs);
    assert(episodes.id() == 2);

    RadarEpisodes generic;
    generic.observe(Target::unknown, 0, kRadarRearmMs, GenericPresence::present);
    assert(generic.id() == 1);
    generic.observe(Target::none, 200, kRadarRearmMs, GenericPresence::absent);
    generic.invalidate();
    generic.observe(Target::unknown, 3000, kRadarRearmMs, GenericPresence::present);
    assert(generic.id() == 1);
    for (std::uint32_t now = 3200; now <= 5200; now += 200) {
        generic.observe(Target::none, now, kRadarRearmMs, GenericPresence::absent);
    }
    generic.observe(Target::unknown, 5400, kRadarRearmMs, GenericPresence::present);
    assert(generic.id() == 2);
}

void testOpticalContact() {
    PulseSignal pulse;
    for (unsigned i = 0; i < 29; ++i) pulse.ingest(config.contactOnIr + 1, 5000, i * 10);
    assert(pulse.reading(280).contact == Contact::candidate);
    pulse.ingest(config.contactOnIr + 1, 5000, 290);
    const auto acquired = pulse.reading(290);
    assert(acquired.contact == Contact::confirmed && acquired.episode == 1);
    assert(acquired.status == Measurement::acquiring && acquired.heartRate == 0 && acquired.spo2 < 0);
    for (unsigned i = 0; i < 18; ++i) pulse.ingest(config.contactOffIr - 1, 1000, 300 + i * 10);
    assert(pulse.reading(470).contact == Contact::none && pulse.episode() == 1);
}

void testSnapshot() {
    Radar radar;
    radar.health = Health::stale;
    radar.target = Target::moving;
    radar.movingCm = 142;
    Optical optical;
    optical.health = Health::ok;
    optical.contact = Contact::confirmed;
    optical.status = Measurement::poor;
    optical.heartRate = 72.5;
    optical.spo2 = 98;
    Snapshot payload;
    assert(encodeSnapshot(payload, "00112233445566778899aabbccddeeff", 65535, 4500000000ULL, radar, optical));
    assert(payload.length == std::strlen(payload.body));
    assert(std::strstr(payload.body, "\"sequence\":65535,\"uptimeMs\":4500000000") != nullptr);
    assert(std::strstr(payload.body, "\"health\":3,\"target\":255,\"movingDistanceCm\":null") != nullptr);
    assert(std::strstr(payload.body, "\"heartRateBpm\":null,\"spo2Percent\":null") != nullptr);
    optical.status = Measurement::valid;
    assert(encodeSnapshot(payload, "00112233445566778899aabbccddeeff", 0, 4500001000ULL, radar, optical));
    assert(std::strstr(payload.body, "\"heartRateBpm\":72.5,\"spo2Percent\":98") != nullptr);
}

int main() {
    testRadarFrames();
    testLd2410dReports();
    testRadarAscii();
    testRadarProbe();
    testReferenceProbe();
    testOperationalAsciiDiagnostics();
    testAsciiSession();
    testRadarRearm();
    testOpticalContact();
    testSnapshot();
}
