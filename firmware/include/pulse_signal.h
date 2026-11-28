#pragma once

#include "hardware_config.h"
#include "telemetry.h"

class PulseSignal {
public:
    void resetContact() {
        contact_ = Contact::none;
        above_ = below_ = 0;
        resetWaveform();
    }

    void ingest(std::uint16_t ir, std::uint16_t red, std::uint64_t timeMs) {
        if (contact_ != Contact::confirmed) {
            if (ir < config.contactOnIr || ir >= kClip) {
                above_ = 0;
                contact_ = Contact::none;
                return;
            }
            contact_ = Contact::candidate;
            if (++above_ < kConfirmSamples) return;
            contact_ = Contact::confirmed;
            contactSince_ = timeMs;
            above_ = 0;
            ++episode_;
        }
        if (ir < config.contactOffIr) {
            resetWaveform();
            if (++below_ >= kReleaseSamples) resetContact();
            return;
        }
        below_ = 0;
        if (ir >= kClip) {
            resetWaveform();
            return;
        }
        if (irDc_ == 0) {
            irDc_ = ir;
            redDc_ = red;
            return;
        }

        irDc_ += 0.025f * (ir - irDc_);
        redDc_ += 0.025f * (red - redDc_);
        irSignal_ += 0.22f * (ir - irDc_ - irSignal_);
        redSignal_ += 0.22f * (red - redDc_ - redSignal_);

        if (windowSamples_ < kMaxPeriod + 1) {
            ++windowSamples_;
            irPower_ += irSignal_ * irSignal_;
            redPower_ += redSignal_ * redSignal_;
            redClipped_ |= red >= kClip;
        }
        if (windowSamples_ > kMaxPeriod) {
            forgetBeats();
            clearWindow();
        }
        if (irSignal_ <= 0) sawTrough_ = true;
        if (!sawTrough_ || irSignal_ < irDc_ * kCrossingFraction) return;
        if (haveBeat_ && windowSamples_ < kMinPeriod) return;

        sawTrough_ = false;
        if (haveBeat_) evaluateBeat(timeMs);
        haveBeat_ = true;
        clearWindow();
    }

    Optical reading(std::uint64_t timeMs) const {
        Optical out;
        out.health = Health::ok;
        out.contact = contact_;
        out.episode = episode_;
        if (contact_ != Contact::confirmed) {
            out.status = contact_ == Contact::candidate ? Measurement::candidate : Measurement::noContact;
            return out;
        }
        const auto age = timeMs - contactSince_;
        out.acquisitionSeconds = age / 1000 > 65535 ? 65535 : static_cast<std::uint16_t>(age / 1000);
        if (goodPeriods_ >= kRequiredPeriods && timeMs - lastEstimate_ <= kEstimateMs) {
            out.status = Measurement::valid;
            out.heartRate = rate_;
            out.spo2 = spo2_;
        } else {
            out.status = age >= 6000 ? Measurement::poor : Measurement::acquiring;
        }
        return out;
    }

    std::uint32_t episode() const { return episode_; }

private:
    // Provisional signal checks for 100 SPS reflectance PPG.
    static constexpr unsigned kConfirmSamples = 30;
    static constexpr unsigned kReleaseSamples = 18;
    static constexpr unsigned kMinPeriod = kOpticalSamplesPerSecond * 3 / 10;
    static constexpr unsigned kMaxPeriod = kOpticalSamplesPerSecond * 15 / 10;
    static constexpr unsigned kRequiredPeriods = 3;
    static constexpr std::uint64_t kEstimateMs = 2000;
    static constexpr std::uint16_t kClip = 65000;
    static constexpr float kCrossingFraction = 0.0015f;
    static constexpr float kMinPerfusion = 0.001f;
    static constexpr float kMaxPerfusion = 0.08f;

    void evaluateBeat(std::uint64_t timeMs) {
        const float irPerfusion = std::sqrt(irPower_ / windowSamples_) / irDc_;
        if (irPerfusion < kMinPerfusion || irPerfusion > kMaxPerfusion) {
            forgetBeats();
            return;
        }
        const float period = static_cast<float>(windowSamples_);
        if (goodPeriods_ > 0 && std::abs(period - meanPeriod_) > 0.20f * meanPeriod_) {
            forgetBeats();
        }
        meanPeriod_ = goodPeriods_ == 0 ? period : 0.75f * meanPeriod_ + 0.25f * period;
        if (goodPeriods_ < kRequiredPeriods) ++goodPeriods_;
        rate_ = 60.0f * kOpticalSamplesPerSecond / meanPeriod_;
        spo2_ = estimateSpO2(irPerfusion);
        lastEstimate_ = timeMs;
    }

    int estimateSpO2(float irPerfusion) const {
        const auto& curve = config.spo2;
        if (!curve.enabled || redClipped_ || redDc_ <= 0 ||
            !std::isfinite(curve.ratioMin) || !std::isfinite(curve.ratioMax) ||
            curve.ratioMin <= 0 || curve.ratioMax <= curve.ratioMin) return -1;
        const float redPerfusion = std::sqrt(redPower_ / windowSamples_) / redDc_;
        if (redPerfusion < kMinPerfusion || redPerfusion > kMaxPerfusion) return -1;
        const float ratio = redPerfusion / irPerfusion;
        if (ratio < curve.ratioMin || ratio > curve.ratioMax) return -1;
        const float spo2 = (curve.quadratic * ratio + curve.linear) * ratio + curve.constant;
        return std::isfinite(spo2) && spo2 >= 1 && spo2 <= 100
            ? static_cast<int>(std::lround(spo2)) : -1;
    }

    void clearWindow() {
        windowSamples_ = 0;
        irPower_ = redPower_ = 0;
        redClipped_ = false;
    }

    void forgetBeats() {
        haveBeat_ = false;
        goodPeriods_ = 0;
        rate_ = meanPeriod_ = 0;
        spo2_ = -1;
    }

    void resetWaveform() {
        forgetBeats();
        clearWindow();
        irDc_ = redDc_ = irSignal_ = redSignal_ = 0;
        sawTrough_ = false;
    }

    Contact contact_ = Contact::none;
    unsigned above_ = 0;
    unsigned below_ = 0;
    unsigned windowSamples_ = 0;
    unsigned goodPeriods_ = 0;
    bool sawTrough_ = false;
    bool haveBeat_ = false;
    bool redClipped_ = false;
    float irDc_ = 0, redDc_ = 0, irSignal_ = 0, redSignal_ = 0;
    float irPower_ = 0, redPower_ = 0, rate_ = 0, meanPeriod_ = 0;
    int spo2_ = -1;
    std::uint32_t episode_ = 0;
    std::uint64_t contactSince_ = 0;
    std::uint64_t lastEstimate_ = 0;
};
