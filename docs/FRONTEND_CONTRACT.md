# Frontend integration contract

Planned API for the separately developed frontend. CP-03M active
transport is SoftAP HTTP JSON. The operator joins SSID `ResQsense-01`
in Android Wi-Fi settings. `RescueRepository.connect` starts 1 Hz GET
polling in the foreground through one application-owned client.
Set/connect accepts the provisional `http://192.168.4.1/telemetry`
endpoint. Recovering stays scheduled only while in the foreground.
`acknowledgeAlarm` and in-memory `getHistory` remain. CP-04 adds
automatic optical assessment from firmware contact/measurement
status. Diagnostic: `lib/main_wifi_diagnostic.dart`.

Missing measurements remain null. No fabricated BPM, SpO2, distance,
or confidence.

## Planned repository

```dart
abstract class RescueRepository {
  Stream<RescueState> get state;

  void setEndpoint(Uri uri);

  Future<void> connect([Uri? uri]);

  Future<void> acknowledgeAlarm();

  Future<void> disconnect();

  List<DetectionEvent> getHistory();

  Future<List<DetectionEvent>> loadDetectionHistory({int limit, int offset});

  Future<List<AssessmentRecord>> loadAssessmentHistory({int limit, int offset});
}
```

BLE `scanDevices` is retired.

History pages are oldest-first, ordered by observation timestamp then
record ID. Use `limit` from 0 to 100 and a nonnegative `offset`.
`AssessmentCompletion.interrupted` describes an episode without an
observed, continuous contact end. Restored assessments are historical.

## Planned RescueState fields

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
