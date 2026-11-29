# ResQsense

**A handheld search-and-rescue sensing probe** that helps a responder notice possible presence, then follow up with optical pulse assessment—offline, on one phone, without a cloud.

ResQsense is an **experimental prototype**, not a clinically or operationally validated rescue instrument. Radar reports possible presence, not identity. A missing pulse does not establish death.

---

## The problem

In collapsed structures and low-connectivity disaster sites, teams need a cheap, battery-powered way to:

1. Sweep for **possible human presence** at a distance.
2. Get an **immediate on-phone cue** when the probe sees a target.
3. Rotate the stick and, if tissue is accessible, **acquire optical heart-rate evidence**.
4. Keep going—**without** toggling search vs assessment modes, and **without** inventing zeros when a sensor fails.

## The product

The physical instrument is a stick with **24 GHz presence radar** (HLK-LD2410D) and a **MAX30100** optical sensor on opposite ends, driven by a **SmartElex ESP32-C6 Pico**. The phone joins the probe’s own Wi-Fi access point and polls a complete JSON snapshot about once per second.

```text
Search with radar  →  audible / haptic alert  →  rotate stick
                 →  optical contact  →  assessment record  →  keep searching
```

Both sensors stay independently active. Optical work never blocks radar alerts. Radar loss does not erase a prior detection or a completed assessment.

---

## Architecture

```mermaid
flowchart LR
  R[HLK-LD2410D radar] --> ESP[ESP32-C6 firmware]
  O[MAX30100 optical] --> ESP
  ESP -->|SoftAP HTTP GET /telemetry| APP[Flutter Android app]
  APP --> DET[Detection engine]
  APP --> ASM[Assessment engine]
  DET --> ALM[Alarm + vibration]
  APP --> SQL[(Local SQLite history)]
  APP --> UI[Field UI]
```

| Layer | Role |
| --- | --- |
| **Firmware** (`firmware/`) | Acquire radar UART and optical I²C independently; publish one JSON document; host SoftAP `ResQsense-01` |
| **Transport** | Phone joins the AP in Android Wi-Fi settings; app GETs `http://192.168.4.1/telemetry` |
| **Domain** | Strict JSON decode; freshness; episode identity; alarms; optical assessment |
| **Persistence** | Event-driven SQLite for detections and assessments (not a raw telemetry log) |
| **UI** | Production field interface in `lib/frontend/`; optional engineering diagnostic |

There is **no cloud**, **no custom Kotlin backend**, and **no AI/TinyML**. One phone per probe. Foreground monitoring only.

Active JSON contract: [`protocol/wifi_json_specification.md`](protocol/wifi_json_specification.md) (v1 fields; hardware confirmation still in progress). Historical BLE GATT remains documented, not used by the live app.

---

## What is implemented

**Probe firmware (source).** PlatformIO project for the C6 Pico: independent radar and optical drivers, 1 Hz JSON publisher, bounded HTTP (single station, route-checked GET, size and time limits). Sensor buses are **opt-in** until wiring is confirmed. SpO₂ stays `null` unless a locally calibrated curve is supplied. See [`firmware/README.md`](firmware/README.md).

**Phone application.** Flutter Android app that:

- Connects only to the approved local telemetry URL (cleartext scoped to `192.168.4.1`).
- Treats **joining Wi-Fi as not yet connected**—readiness requires a validated JSON document.
- Raises a **finite audible alarm and vibration** on a new radar detection episode; repeats of the same episode do not restart the tone.
- Starts **optical assessment automatically** from firmware contact and measurement status—no search/assess toggle.
- Distinguishes **live** vitals from **historical** readings after contact ends or data goes stale.
- Recovers from dropped links with bounded backoff; a confirmed firmware **boot ID** change starts a new episode namespace.
- Restores detection/assessment history from SQLite **without replaying alarms**.

**Interface.** Production entry `lib/main.dart` is a five-destination field UI (Overview, Live, Assess, Devices, History) translated from a Stitch design system: dark graphite canvas, teal for nominal controls, amber for caution, red reserved for presence alerts and urgent faults. Tabular telemetry; missing values render as unavailable, never as fake zeros. Engineering diagnostic: `lib/main_wifi_diagnostic.dart`.

**Engineering choices worth noticing**

- **Firmware owns contact and validity.** The phone does not invent BPM/SpO₂ from arbitrary thresholds.
- **Episode counters own identity.** Alarms and assessments key on device + boot + firmware episode, including wraparound-safe sequence handling.
- **Null means unknown.** Unavailable measurements are not coerced to zero.
- **Radar–optical association is unconfirmed.** History may store an optional detection reference; the UI does not claim the same person was measured twice.
- **Failure isolation.** Optical error does not fabricate a radar target; storage failure does not stop live monitoring.

Physical interoperability, APK sign-off, and on-device visual comparison remain **human-owned verification**—they are not claimed here. Checkpoint status and open issues live in [`context.md`](context.md) and [`contribution-ledger.md`](contribution-ledger.md).

---

## Interface map

| Destination | Purpose |
| --- | --- |
| **Overview** | Connection, monitoring, presence, acknowledge alert |
| **Live** | Independent radar and optical instruments |
| **Assess** | Contact phase, live vs historical HR / SpO₂ |
| **Devices** | Probe SSID and telemetry endpoint (system Wi-Fi join) |
| **History** | Persisted detections and assessments, labeled as recorded—not live |

Design source: `docs/stitch_resqsense_ui_ux_design_system/`. Presentation maps `RescueRepository` / `RescueState`; widgets do not own HTTP or decode.

---

## Setup

**App** (Flutter 3.50.x / Dart 3.14.x, Android toolchain):

```text
flutter pub get
flutter run
```

Engineering diagnostic:

```text
flutter run -t lib/main_wifi_diagnostic.dart
```

On a phone: Settings → Wi-Fi → **ResQsense-01** (no internet required) → open the app → Connect. Readiness is a successful `/telemetry` decode, not association with the SSID.

Deterministic tests (protocol, domain, history, presentation) live under `test/`. They use fixtures, not live sensors.

**Firmware** (PlatformIO; compile/flash/physical results not claimed in this README):

```text
cd firmware
pio run -e smartelex_c6_pico
```

Copy `firmware/include/local_config.example.h` to `local_config.h` only after wiring review. Keep radar/optical flags false until the actual assembly is checked. Details: [`firmware/README.md`](firmware/README.md).

---

## Limitations (scientific)

- Presence is **possible detection**, not occupancy proof or identity.
- Advertised radar range is **not** rubble penetration depth.
- No detection does **not** prove absence of humans.
- MAX30100 needs appropriate tissue contact; failed acquisition is not death.
- Prototype is **offline-first and foreground-only**; it does not guarantee locked-screen delivery.

---

## Repository map

| Path | Contents |
| --- | --- |
| `lib/` | Android app: transport, domain, SQLite, production UI |
| `firmware/` | ESP32-C6 PlatformIO firmware |
| `protocol/` | JSON (active) and historical BLE contracts |
| `docs/` | Architecture, frontend contract, validation, security |
| `docs/stitch_resqsense_ui_ux_design_system/` | Stitch HTML / design-system source |

Internal execution notes: [`AGENTS.md`](AGENTS.md), [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), [`docs/FRONTEND_CONTRACT.md`](docs/FRONTEND_CONTRACT.md), [`docs/SECURITY.md`](docs/SECURITY.md).
