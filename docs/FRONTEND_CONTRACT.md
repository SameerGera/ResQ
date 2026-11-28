# Frontend integration contract

API consumed by the production frontend in `lib/frontend/`. CP-03M active
transport is SoftAP HTTP JSON. The operator joins SSID `ResQsense-01`
in Android Wi-Fi settings. `RescueRepository.connect` starts 1 Hz GET
polling in the foreground through one application-owned client.
Set/connect accepts the provisional `http://192.168.4.1/telemetry`
endpoint. Recovering stays scheduled only while in the foreground.
`acknowledgeAlarm` and in-memory `getHistory` remain. CP-04 adds
automatic optical assessment from firmware contact/measurement
status. Production: `lib/main.dart`. Diagnostic: `lib/main_wifi_diagnostic.dart`.

Missing measurements remain null. No fabricated BPM, SpO2, distance,
or confidence.

## Repository

```dart
abstract class RescueRepository {
  RescueState get current;
  Stream<RescueState> get state;

  void start();
  void setForeground(bool foreground);
  Future<void> dispose();

  void setEndpoint(Uri uri);

  Future<void> connect([Uri? uri]);

  Future<void> acknowledgeAlarm();

  Future<void> disconnect();

  List<DetectionEvent> getHistory();

  Future<List<DetectionEvent>> loadDetectionHistory({int limit = 20, int offset = 0});

  Future<List<AssessmentRecord>> loadAssessmentHistory({int limit = 20, int offset = 0});
}
```

BLE `scanDevices` is retired.

History pages are oldest-first, ordered by observation timestamp then
record ID. Use `limit` from 0 to 100 and a nonnegative `offset`.
`AssessmentCompletion.interrupted` describes an episode without an
observed, continuous contact end. Restored assessments are historical.

## RescueState fields

- Connection state
- Telemetry endpoint / SSID
- HTTP status and recoverable network/parser errors
- Monitoring active
- Radar reading
- Radar health
- Optical contact state
- Assessment phase and active/completed episode
- Live vs historical heart rate and SpO2
- Vital reading
- Measurement status
- Alarm / acknowledgement state
- Latest detection event and bounded recent history
- Database readiness, persisted counts, recoverable storage errors
- Audio / vibration recoverable output errors
- Last valid packet time
- Independent stream freshness

## Distinguishable UI states

Connection:

- Disconnected
- Connecting (polling until first valid JSON)
- Recovering (bounded retry; historical records retained)
- Ready (validated telemetry received)

Radar (may coexist with optical states):

- No target detected
- Possible target detected
- Radar unavailable

Optical / vitals:

- No optical contact
- Contact candidate
- Acquiring
- Valid optical measurement (live)
- Poor signal
- Sensor error
- Stale / unavailable
- Contact ended (historical measurements retained, not live)

There is no manually initiated assessment mode.

Radar and optical states may coexist because both sensors stay
independently active even though they arrive in one JSON document.

## CP-07A frontend mapping

- One app-owned repository handles lifecycle, connection and acknowledgement.
  Android system settings handle joining the probe Wi-Fi. The UI presents
  the approved endpoint from repository state and offers no scan or manual
  assessment modes.
- The History tab uses both paged repository reads and presents detection and
  assessment records independently. The backend can fall back to in-memory
  results after a storage read error and exposes no per-record provenance.
  The UI displays the storage error and labels rows as recorded history.
- Battery, RSSI, measured signal quality and optical trend samples are
  unavailable from the current contract. The UI can show the reported
  poor-signal state. Alarm state reflects acknowledgement, and output errors
  are separate. Actual audio playback state and acknowledgement timestamps
  for saved detections are unavailable.
