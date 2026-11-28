# ResQsense BLE protocol (SUPERSEDED)

**Historical.** Active mobile transport is provisional SoftAP HTTP JSON:
`protocol/wifi_json_specification.md`. Do not use this BLE GATT contract
for new application code. Do not rewrite historical decoder tests.

Canonical firmware-to-mobile BLE contract. Version 1. JSON was not a
BLE wireless transport.

ESP32: BLE peripheral / GATT server. Android: BLE central / GATT client.
Maximum simultaneous connected clients: 1.

Advertised device name: `ResQsense-01`

## Service and characteristics

Service: `7e510000-8e21-4b6c-9f12-52e590000001`

| Characteristic | UUID | Properties |
| --- | --- | --- |
| DEVICE_INFO | `7e510001-8e21-4b6c-9f12-52e590000001` | READ |
| RADAR_DATA | `7e510002-8e21-4b6c-9f12-52e590000001` | READ, NOTIFY |
| VITAL_DATA | `7e510003-8e21-4b6c-9f12-52e590000001` | READ, NOTIFY |
| DEVICE_STATUS | `7e510004-8e21-4b6c-9f12-52e590000001` | READ, NOTIFY |
| CONTROL | `7e510005-8e21-4b6c-9f12-52e590000001` | WRITE WITH RESPONSE |

CONTROL command: `0x01` = request current telemetry snapshots.
CONTROL is a one-byte command, not a telemetry packet. Other values are
unsupported. CONTROL does not switch sensor modes.

## General packet format

Protocol version: 1.

All telemetry and device information packets: exactly 20 bytes.
All multibyte integers: little-endian. Offsets: zero-based.

Shared header:

| Offset | Type | Meaning |
| --- | --- | --- |
| 0 | uint8 | Protocol version |
| 1 | uint8 | Packet type |
| 2–3 | uint16 | Sequence number |
| 4–7 | uint32 | Device uptime in milliseconds |

Packet types:

| Value | Type |
| --- | --- |
| 0x01 | RADAR_DATA |
| 0x02 | VITAL_DATA |
| 0x03 | DEVICE_STATUS |
| 0x04 | DEVICE_INFO |

Independent sequence counters per telemetry characteristic.
Sequence numbers wrap modulo 65536. Uptime wraps modulo 2^32.
Reading cached snapshots does not independently advance sequence numbers.

DEVICE_INFO is static for one boot. Its sequence and uptime must both
be zero.

Validate packet type against the expected characteristic. Do not decode
by packet length alone. Firmware must use explicit serialization, not
native C++ struct memory.

## RADAR_DATA (20 bytes)

| Offset | Type | Meaning |
| --- | --- | --- |
| 0–7 | header | Shared header |
| 8 | uint8 | Radar health |
| 9 | uint8 | Target state |
| 10–11 | uint16 | Moving distance, cm |
| 12–13 | uint16 | Stationary distance, cm |
| 14 | uint8 | Moving energy |
| 15 | uint8 | Stationary energy |
| 16–19 | uint32 | Detection episode counter |

Health: 0 INITIALIZING, 1 OK, 2 ERROR, 3 STALE, 255 UNKNOWN.
Target: 0 NO_TARGET, 1 MOVING, 2 STATIONARY, 3 BOTH, 255 UNKNOWN.

These are normalized ResQsense wire values. Firmware maps native radar
values explicitly.

Distance sentinel: 65535 = unavailable.
Energy: 0–100 = measurement; 255 = unavailable.
Radar energy is not probability or confidence.

Presence derivation:

- Health OK + MOVING / STATIONARY / BOTH → possible target detected
- Health OK + NO_TARGET → no current target detected
- UNKNOWN or unhealthy radar → detection unavailable

If radar health is not OK: target state must be UNKNOWN; distances and
energy fields must be unavailable.

Detection episode counter: starts at zero per boot; increments on the
first valid positive detection of an episode; retains value during
continuous detection; rearms after two seconds of sustained valid
absence; sensor error or stale data does not count as absence; wraps
modulo 2^32. Firmware owns episode counting.

## VITAL_DATA (20 bytes)

| Offset | Type | Meaning |
| --- | --- | --- |
| 0–7 | header | Shared header |
| 8 | uint8 | Measurement status |
| 9 | uint8 | Optical contact state |
| 10–11 | uint16 | Heart rate multiplied by 10 |
| 12 | uint8 | Estimated SpO2 percentage |
| 13 | uint8 | Measurement validity flags |
| 14–17 | uint32 | Contact episode counter |
| 18–19 | uint16 | Acquisition duration, seconds |

Measurement status: 0 NO_CONTACT, 1 CONTACT_CANDIDATE, 2 ACQUIRING,
3 VALID, 4 POOR_SIGNAL, 5 SENSOR_ERROR, 255 UNKNOWN.

Contact state: 0 NO_CONTACT, 1 CANDIDATE, 2 CONFIRMED, 255 UNKNOWN.

Heart rate sentinel: 65535 = unavailable.
SpO2 sentinel: 255 = unavailable.

Validity flags: bit 0 valid heart rate; bit 1 valid SpO2 estimate;
bits 2–7 reserved, must be zero.

Valid heart rate without valid SpO2 is supported.

VALID requires: confirmed optical contact; valid heart rate flag;
heart rate greater than zero; non-sentinel heart rate.

Valid SpO2 wire range: 0–100 (encoding range, not a clinical guarantee).

A clear validity flag requires its associated measurement field to
contain the unavailable sentinel.

If measurement status is not VALID: both validity flags must be clear;
both measurement fields must be unavailable.

Contact/status consistency:

| Status | Required contact |
| --- | --- |
| NO_CONTACT | NO_CONTACT |
| CONTACT_CANDIDATE | CANDIDATE |
| ACQUIRING | CONFIRMED |
| VALID | CONFIRMED |
| POOR_SIGNAL | CONFIRMED |
| SENSOR_ERROR | UNKNOWN |
| UNKNOWN | UNKNOWN |

Contact episode counter: starts at zero per boot; increments when
optical contact becomes confirmed; retains value during contact;
retains last value after contact removal; wraps modulo 2^32.

Acquisition duration: seconds since confirmed optical contact;
saturates at 65535; zero when contact is absent.

Firmware owns contact detection and PPG validity. Missing pulse data
never establishes death.

## DEVICE_STATUS (20 bytes)

| Offset | Type | Meaning |
| --- | --- | --- |
| 0–7 | header | Shared header |
| 8–15 | 8 bytes | Boot identifier |
| 16 | uint8 | Radar health |
| 17 | uint8 | Optical sensor health |
| 18 | uint8 | Reserved, zero |
| 19 | uint8 | Reserved, zero |

Health enumeration matches RADAR_DATA.

Boot identifier: opaque randomly generated eight-byte value, stable
for one ESP32 boot, regenerated after reboot. Represent in Dart as a
fixed-width hexadecimal string. Not a permanent device identity.

## DEVICE_INFO (20 bytes)

| Offset | Type | Meaning |
| --- | --- | --- |
| 0–7 | header | Shared header |
| 8–15 | 8 bytes | Boot identifier |
| 16 | uint8 | Firmware major version |
| 17 | uint8 | Firmware minor version |
| 18 | uint8 | Firmware patch version |
| 19 | uint8 | Reserved, zero |

Header sequence and uptime must both be zero. Boot identifier must
match DEVICE_STATUS for the same boot. Reject nonzero reserved fields.
Cross-packet boot consistency belongs to later connection services,
not the standalone decoder.

## Transmission schedule

- RADAR_DATA: 5 Hz periodic; immediate notify on presence transitions.
- VITAL_DATA: 1 Hz periodic; immediate notify on contact transitions.
- DEVICE_STATUS: 1 Hz periodic.

Both sensors independently active. Radar transmission never waits for
pulse acquisition. No AI characteristics.

## Future application lifecycle (not implemented in CP-00)

- Exactly one application-level BLE connection owner.
- Validate DEVICE_INFO and DEVICE_STATUS on connection.
- Boot changes invalidate old sequence tracking.
- Radar freshness timeout: 2 seconds.
- Vitals freshness timeout: 3 seconds.
- Device status freshness timeout: 3 seconds.
- Local monotonic elapsed time for freshness checks.
- Sequence arithmetic supports wraparound.
- Duplicate episode counters suppress duplicate alarms.
- Fresh positive detection on initial connection remains eligible
  for an alarm.
- Reconnecting within the same boot must not replay an already
  acknowledged detection episode.
- Retain previous detection records after radar loss.
- Confirmed contact automatically begins assessment.
- Contact removal finalizes assessment.
- Radar-to-vitals association remains unconfirmed.
- Missing data becomes null or unavailable.
- No runtime simulation fallback.

Freshness thresholds are provisional engineering defaults, subject to
actual hardware validation.
