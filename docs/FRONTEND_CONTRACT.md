# Frontend integration contract

Planned API for the separately developed frontend. CP-02 implements a
concrete `RescueRepository` subset: discovery, explicit connect/cancel/
disconnect, and reactive `RescueState` with independent radar, vital,
and device-status packets. Not implemented: `startMonitoring`,
`acknowledgeAlarm`, `getHistory`, alarms, or assessment. The diagnostic
uses this repository; it is not the production frontend.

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
- Alarm state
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
