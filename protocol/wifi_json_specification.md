# ResQsense Wi-Fi JSON telemetry (PROVISIONAL)

**Status:** Proposed mobile integration contract. **Not confirmed by
the firmware team.** Field names, path, and address may change.

Supersedes the active use of `protocol/specification.md` (BLE GATT,
historical).

## Transport (provisional defaults)

- ESP32 SoftAP. Phone joins the AP in Android system Wi-Fi settings.
- SSID: `ResQsense-01`
- Base: `http://192.168.4.1`
- Method: HTTP GET
- Path: `/telemetry`
- Interval: 1000 ms
- Complete JSON document per response (radar + optical + device)
- No internet, router, or cloud
- Constants live in `lib/core/protocol/wifi_transport.dart`

Joining the SSID is not proof of telemetry. Readiness requires one
validated JSON document.

The current app accepts the exact provisional endpoint above.

## JSON object (provisional)

Integer enumerations reuse BLE wire values from
`protocol/specification.md` (historical). Null means unavailable.
Do not send fabricated zeros for missing measurements.

```json
{
  "protocolVersion": 1,
  "sequence": 42,
  "uptimeMs": 123456,
  "bootId": "a1b2c3d4e5f6a7b8",
  "firmwareMajor": 0,
  "firmwareMinor": 1,
  "firmwarePatch": 0,
  "radar": {
    "health": 1,
    "target": 1,
    "movingDistanceCm": 142,
    "stationaryDistanceCm": null,
    "movingEnergy": 84,
    "stationaryEnergy": null,
    "detectionEpisode": 7
  },
  "optical": {
    "health": 1,
    "contact": 2,
    "status": 3,
    "heartRateBpm": 72.5,
    "spo2Percent": 98,
    "contactEpisode": 3,
    "acquisitionDurationSeconds": 12
  }
}
```

### Required for a valid document

- `protocolVersion` = 1
- `sequence` ≥ 0 (monotonic per boot; duplicates are not new observations)
- `uptimeMs` ≥ 0
- `bootId` non-empty string
- `radar` object with `health`, `target`, `detectionEpisode`

### Optional

- `firmwareMajor` / `firmwareMinor` / `firmwarePatch` (ints; omit → unavailable)
- `optical` object. If present, `health`, `contact`, `status`,
  `contactEpisode`, `acquisitionDurationSeconds` are required.
  Measurements may be null.
- Radar distances and energies may be null independently of target.

### Generic radar presence (optional v1 extension)

Send `radar.genericPresence` and `radar.genericDistanceCm` together.
Omitting both means the extension was not supplied. Explicit nulls for
both mean generic presence is unknown and make no assertion about typed
data. A non-null presence must be a JSON boolean and requires OK health
and null or omitted typed distances and energies:

| Generic presence | Generic distance | Target | Meaning |
| --- | --- | --- | --- |
| `true` | Integer 1-65534 cm | `255` | Unclassified presence from valid ASCII distance |
| `false` | `null` | `0` | Explicit absence from valid ASCII `OFF` |

Reject a radar section that supplies only one key, an invalid type or
bound, or contradictory fields. Optical validation stays independent.
The ESP32 omits the pair for typed binary, stale, error, unavailable and
probe snapshots. The prior v1 decoder ignores these keys and accepts
the surrounding snapshot, but a positive record with target 255 stays
unavailable and cannot raise a detection in that client.

Generic and typed detections share the boot-scoped episode counter. The
next detection is eligible to start a new episode only after two seconds
of sustained fresh, explicit absence. Malformed records, stale periods,
and missing records do not count toward absence.

### Enumerations (wire integers)

Radar `health` / optical `health`: 0 initializing, 1 ok, 2 error, 3 stale, 255 unknown.

Radar `target`: 0 no target, 1 moving, 2 stationary, 3 both, 255 unknown.

Optical `contact`: 0 none, 1 candidate, 2 confirmed, 255 unknown.

Optical `status`: 0 no contact, 1 candidate, 2 acquiring, 3 valid, 4 poor, 5 error, 255 unknown.

## Mobile validation pending firmware agreement

- The app accepts uint16 document sequences and uses modular ordering.
  Each reboot needs a unique boot ID. The app bounds displayable boot
  IDs to 128 characters and rejects blank IDs and control characters.
- The app treats malformed sensor sections as unavailable independently.
  An accepted sibling section can still be evaluated. The schema
  remains provisional, including the required radar field above.
- The app applies existing wire bounds for distances, energy, counters,
  measurement encoding and acquisition duration. Optical values are
  exposed only with healthy, confirmed, valid optical telemetry.
- A new document sequence proves ordering within the app's observed
  boot stream. Firmware must confirm sensor sample age and contact
  counter retention at release before physical acceptance.

## Open firmware questions

- Confirm SSID, IP, path, method, and poll vs push.
- Confirm JSON field names and nesting.
- Confirm sequence width and wrap policy.
- Confirm whether `optical` may be omitted when the sensor is down.
- Confirm boot-id format.
