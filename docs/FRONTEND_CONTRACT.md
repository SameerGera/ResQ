# Frontend integration contract

Planned API for the separately developed frontend. CP-02 implements
discovery, explicit connect/cancel/disconnect, and reactive telemetry.
CP-03 adds `acknowledgeAlarm`, in-memory `getHistory`, detection
episode state, alarm/acknowledgement, and foreground monitoring (wake
lock) while the connection is READY. Monitoring starts from READY +
foreground; there is no extra search/assessment switch.
`startMonitoring` / `stopMonitoring` remain unused by the diagnostic.
Assessment is not implemented. The diagnostic uses this repository; it
is not the production frontend.

Authorized refinements may occur in later checkpoints. Missing
measurements remain null. No fabricated BPM, SpO2, distance, or
confidence.

## Planned repository

```dart
abstract class RescueRepository {
  Stream<RescueState> get state;

  Stream<List<RescueDevice>> scanDevices();

  Future<void> connect(String deviceId);

  Future<void> startMonitoring();

  Future<void> stopMonitoring();

  Future<void> acknowledgeAlarm();

  Future<void> disconnect();

  Future<List<DetectionEvent>> getHistory();
}
```

## Planned RescueState fields

- Connection state
- Connected device
- Monitoring active
- Radar reading
- Radar health
- Optical contact state
- Vital reading
- Measurement status
- Current assessment state
- Alarm / acknowledgement state
- Latest detection event and bounded recent history
- Audio / vibration recoverable output errors
- Last valid packet time
- Independent stream freshness
- Recoverable error information

## Distinguishable UI states

Connection:

- Disconnected
- Connecting
- Connected, awaiting telemetry

Radar (may coexist with optical states):

- No target detected
- Possible target detected
- Radar unavailable

Optical / vitals:

- No optical contact
- Acquiring
- Valid optical measurement
- Poor signal
- Sensor error

There is no manually initiated assessment mode.

Radar and optical states may coexist because both sensors stay
independently active.
