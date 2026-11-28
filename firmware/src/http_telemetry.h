#pragma once

#include "telemetry.h"

class HttpTelemetry {
public:
    bool begin();
    void poll(std::uint32_t now, const Snapshot& snapshot);

private:
    void closeClient();
    void handleRequest(std::uint32_t now, const Snapshot& snapshot);
    void respond(const char* status, const char* body, std::size_t length,
                 bool json = false, bool retry = false);

    static constexpr std::uint32_t kDeadlineMs = 900;
    static constexpr std::uint32_t kMinimumIntervalMs = 750;
    int listener_ = -1;
    int client_ = -1;
    std::uint32_t acceptedAt_ = 0;
    // One station is allowed on the SoftAP. This probe-wide cap covers that
    // station across TCP connections and address changes.
    std::uint32_t lastServed_ = 0;
    bool served_ = false;
    char request_[1536]{};
    std::size_t requestSize_ = 0;
    char response_[kSnapshotCapacity + 256]{};
    std::size_t responseSize_ = 0;
    std::size_t sent_ = 0;
};
