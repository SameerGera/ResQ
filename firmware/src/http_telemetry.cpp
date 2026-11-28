#include "http_telemetry.h"
#include <cerrno>
#include <cstring>
#include <fcntl.h>
#include <lwip/sockets.h>

namespace {
bool retryable() {
    return errno == EAGAIN || errno == EWOULDBLOCK || errno == EINTR;
}
} // namespace

bool HttpTelemetry::begin() {
    listener_ = lwip_socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    if (listener_ < 0) return false;
    sockaddr_in address{};
    address.sin_family = AF_INET;
    address.sin_port = htons(80);
    address.sin_addr.s_addr = htonl(0xc0a80401u);
    if (lwip_fcntl(listener_, F_SETFL, O_NONBLOCK) == 0 &&
        lwip_bind(listener_, reinterpret_cast<const sockaddr*>(&address), sizeof address) == 0 &&
        lwip_listen(listener_, 2) == 0) {
        return true;
    }
    lwip_close(listener_);
    listener_ = -1;
    return false;
}

void HttpTelemetry::poll(std::uint32_t now, const Snapshot& snapshot) {
    if (listener_ < 0) return;
    if (client_ < 0) {
        client_ = lwip_accept(listener_, nullptr, nullptr);
        if (client_ < 0) return;
        if (lwip_fcntl(client_, F_SETFL, O_NONBLOCK) != 0) {
            closeClient();
            return;
        }
        acceptedAt_ = now;
    }
    if (elapsed(now, acceptedAt_, kDeadlineMs)) {
        closeClient();
        return;
    }
    if (responseSize_ != 0) {
        const auto n = lwip_send(client_, response_ + sent_, responseSize_ - sent_, MSG_DONTWAIT);
        if (n > 0) {
            sent_ += static_cast<std::size_t>(n);
            if (sent_ == responseSize_) closeClient();
        } else if (n == 0 || !retryable()) {
            closeClient();
        }
        return;
    }

    auto available = sizeof request_ - requestSize_;
    if (available > 256) available = 256;
    const auto n = lwip_recv(client_, request_ + requestSize_, available, MSG_DONTWAIT);
    if (n <= 0) {
        if (n == 0 || !retryable()) closeClient();
        return;
    }
    const auto scanFrom = requestSize_ >= 3 ? requestSize_ - 3 : 0;
    requestSize_ += static_cast<std::size_t>(n);
    for (auto i = scanFrom; i + 4 <= requestSize_; ++i) {
        if (std::memcmp(request_ + i, "\r\n\r\n", 4) == 0) {
            handleRequest(now, snapshot);
            return;
        }
    }
    if (requestSize_ == sizeof request_) respond("431 Request Header Fields Too Large", "", 0);
}

void HttpTelemetry::handleRequest(std::uint32_t now, const Snapshot& snapshot) {
    std::size_t firstLineEnd = 0;
    while (firstLineEnd + 2 <= requestSize_ &&
           std::memcmp(request_ + firstLineEnd, "\r\n", 2) != 0) ++firstLineEnd;
    constexpr char prefix[] = "GET ";
    constexpr char route[] = "GET /telemetry HTTP/1.";
    if (firstLineEnd < sizeof prefix - 1 ||
        std::memcmp(request_, prefix, sizeof prefix - 1) != 0) {
        respond("405 Method Not Allowed", "", 0);
    } else if (firstLineEnd != sizeof route ||
               std::memcmp(request_, route, sizeof route - 1) != 0 ||
               (request_[sizeof route - 1] != '1' && request_[sizeof route - 1] != '0')) {
        respond("404 Not Found", "", 0);
    } else if (served_ && !elapsed(now, lastServed_, kMinimumIntervalMs)) {
        respond("429 Too Many Requests", "", 0, false, true);
    } else if (snapshot.length == 0) {
        respond("503 Service Unavailable", "", 0);
    } else {
        served_ = true;
        lastServed_ = now;
        // Capture the published bytes before returning to the sensor loop.
        respond("200 OK", snapshot.body, snapshot.length, true);
    }
}

void HttpTelemetry::respond(const char* status, const char* body, std::size_t length,
                            bool json, bool retry) {
    const int n = std::snprintf(response_, sizeof response_,
        "HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %zu\r\n"
        "Cache-Control: no-store\r\nConnection: close\r\n%s\r\n",
        status, json ? "application/json" : "text/plain", length,
        retry ? "Retry-After: 1\r\n" : "");
    if (n < 0 || static_cast<std::size_t>(n) >= sizeof response_ ||
        length > sizeof response_ - static_cast<std::size_t>(n)) {
        closeClient();
        return;
    }
    std::memcpy(response_ + n, body, length);
    responseSize_ = static_cast<std::size_t>(n) + length;
}

void HttpTelemetry::closeClient() {
    lwip_close(client_);
    client_ = -1;
    requestSize_ = sent_ = responseSize_ = 0;
}
