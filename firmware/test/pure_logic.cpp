#include <cassert>
#include <cstring>
#include "hardware_config.h"
#include "pulse_signal.h"
#include "radar_ascii.h"
#include "radar_frame.h"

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

    const auto generic = asciiRadarReading(Result::distance);
    assert(generic.health == Health::ok && generic.target == Target::unknown);
    assert(generic.movingCm == -1 && generic.stationaryCm == -1);
    assert(generic.movingEnergy == -1 && generic.stationaryEnergy == -1 && generic.episode == 0);
    assert(asciiRadarReading(Result::absence).target == Target::none);
    Snapshot payload;
    assert(encodeSnapshot(payload, "00112233445566778899aabbccddeeff", 1, 1000, generic, Optical{}));
    assert(std::strstr(payload.body, "\"health\":1,\"target\":255,\"movingDistanceCm\":null,"
                      "\"stationaryDistanceCm\":null,\"movingEnergy\":null,\"stationaryEnergy\":null"));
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
    testRadarAscii();
    testRadarRearm();
    testOpticalContact();
    testSnapshot();
}
