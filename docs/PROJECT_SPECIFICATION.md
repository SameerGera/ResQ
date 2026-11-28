# ResQsense product specification

Canonical product requirements for the experimental ResQsense probe.
Protocol layouts live in `protocol/specification.md`.

## Core workflow

Connect → Scan → Detect → Audible alert → Rotate stick → Optical
contact → Acquire vitals → Record assessment → Continue searching.

The operator searches with the radar end. On possible human presence
the connected Android phone issues an immediate audible alert. The
operator may rotate the stick and place the optical sensor on
accessible tissue. Optical contact automatically starts assessment.
Both sensors remain independently active.

## Mandatory requirements

- Independent radar and optical streams (neither waits on the other).
- Immediate radar-driven audible alarm on eligible positive detection.
- Duplicate alarm suppression for the same detection episode.
- Automatic contact-based assessment (no manual search/assessment switch).
- Explicit unavailable measurement states (null/sentinel, not fake zeros).
- Automatic BLE reconnection after drop, within one connected phone.
- Independent sensor failure handling (one sensor error does not invent
  the other stream).
- Detection records retained after stick rotation / radar reorientation.
- Offline-first operation; no external backend.
- Foreground monitoring only.
- Real hardware only. No runtime mocks, simulated hardware, dummy
  firmware, fabricated readings, or automatic simulation fallback.
  Deterministic decoder unit-test vectors are not application telemetry.

## Locked product decisions

- BLE GATT; advertised name `ResQsense-01`.
- One connected phone per ESP32.
- No cloud infrastructure.
- No custom native Kotlin backend.
- No AI or TinyML.
- Automatic optical contact detection (firmware-owned).

## Out of scope

- AI/ML classification or identity.
- Cloud infrastructure or multi-device backends.
- Background or locked-screen alert guarantees.
- Native Kotlin services.
- Multiple connected phones.
- Manual search/assessment mode switching.
- Medical diagnosis.
- Automated life/death classification.

## Scientific and operational limitations

- Radar reports possible presence, not confirmed identity.
- Advertised range is not rubble penetration depth.
- Moving the radar can introduce misleading reflections.
- No radar detection does not establish absence of humans.
- MAX30100 requires appropriate optical tissue contact.
- Failed pulse acquisition does not establish death.
- Optical contact is not victim identification.
- Automatic radar-to-vital association is unconfirmed.

ResQsense is an experimental prototype, not a clinically or
operationally validated rescue instrument.

## Ownership

- Firmware: UART radar, I2C optical, contact detection, measurement
  validity, sensor health, episode counters, BLE publication.
- Mobile backend: discovery, connection, decode, freshness, detection
  episodes, alerts, assessment lifecycle, reconnection, local history,
  reactive state.
- Frontend (separate): rendering, device selection, monitoring
  controls, visualization, historical presentation.
- Human: scope, protocol revisions, destructive actions, physical
  acceptance.
