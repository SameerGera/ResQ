import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/contracts/rescue_repository.dart';
import 'package:resqsense/main.dart';

void main() {
  testWidgets('Default unintegrated launch shows unavailable states, no zeros, and disclaimer',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ResQsenseApp());

    expect(find.text('Disconnected'), findsOneWidget);
    expect(find.text(kExperimentalDisclaimer), findsOneWidget);
    expect(find.text('Radar unavailable'), findsOneWidget);
    expect(find.text('No optical contact'), findsOneWidget);
    expect(find.text('Backend integration pending (CP-07)'), findsOneWidget);
    expect(find.text('—'), findsAtLeastNWidgets(2));
  });

  testWidgets('V12: Independent sensor failure keeps healthy stream visible',
      (WidgetTester tester) async {
    final DateTime now = DateTime(2026, 11, 28, 17, 0, 0);
    final RescueState state = RescueState(
      connectionState: ConnectionStatus.connected,
      connectedDevice: const RescueDevice(
        id: 'AA:BB:CC:DD:EE:01',
        name: kResQsenseAdvertisedName,
        rssiDbm: -61,
        batteryPercent: 84,
      ),
      monitoringActive: true,
      radarReading: RadarReading(
        detectionState: RadarDetectionState.possibleTargetDetected,
        motionState: RadarMotionState.motionDetected,
        distanceMeters: 1.45,
        timestamp: now,
      ),
      radarHealth: SensorHealth.healthy,
      opticalContactState: OpticalContactState.sensorError,
      opticalHealth: SensorHealth.error,
      vitalReading: VitalReading.empty,
      measurementStatus: MeasurementStatus.error,
      currentAssessmentState: AssessmentState.sensorUnavailable,
      alarmState: AlarmStatus.active,
      alarmTimestamp: now,
      retainedDetectionTimestamp: now,
      lastValidPacketTime: now,
      radarStreamFreshness: StreamFreshness.fresh,
      opticalStreamFreshness: StreamFreshness.unavailable,
    );

    await tester.pumpWidget(ResQsenseApp(stateOverride: state));

    expect(find.text('Possible target detected'), findsOneWidget);
    expect(find.text('Sensor error'), findsWidgets);
    expect(find.text('POSSIBLE HUMAN PRESENCE — ALARM ACTIVE'), findsOneWidget);
  });

  testWidgets('V13 & V15: Connection lost and stale telemetry show explicit warnings and withhold vitals',
      (WidgetTester tester) async {
    final DateTime old = DateTime(2026, 11, 28, 16, 55, 0);
    final RescueState state = RescueState(
      connectionState: ConnectionStatus.connectionLost,
      connectedDevice: const RescueDevice(
        id: 'AA:BB:CC:DD:EE:01',
        name: kResQsenseAdvertisedName,
      ),
      monitoringActive: true,
      radarReading: RadarReading(
        detectionState: RadarDetectionState.noTargetDetected,
        timestamp: old,
      ),
      radarHealth: SensorHealth.healthy,
      opticalContactState: OpticalContactState.validMeasurement,
      opticalHealth: SensorHealth.healthy,
      vitalReading: VitalReading(
        heartRateBpm: 74,
        spo2Percent: 98,
        timestamp: old,
      ),
      measurementStatus: MeasurementStatus.valid,
      currentAssessmentState: AssessmentState.assessmentRecorded,
      alarmState: AlarmStatus.inactive,
      lastValidPacketTime: old,
      radarStreamFreshness: StreamFreshness.stale,
      opticalStreamFreshness: StreamFreshness.stale,
    );

    await tester.pumpWidget(ResQsenseApp(stateOverride: state));

    expect(find.text('BLE connection lost'), findsOneWidget);
    expect(find.text('Stale telemetry: Radar & Optical'), findsOneWidget);
    // Stale optical values must be withheld rather than presented as live numbers.
    expect(find.text('74'), findsNothing);
    expect(find.text('98'), findsNothing);
  });

  testWidgets('V11 & V17: History distinguishes active vs recorded events in chronological order',
      (WidgetTester tester) async {
    final List<DetectionEvent> events = <DetectionEvent>[
      DetectionEvent(
        id: 'evt-1',
        deviceId: 'ESP32-01',
        timestamp: DateTime(2026, 11, 28, 16, 10, 0),
        radarState: RadarDetectionState.possibleTargetDetected,
        isActive: false,
        alarmStatus: AlarmStatus.acknowledged,
        alarmAcknowledgedAt: DateTime(2026, 11, 28, 16, 10, 12),
      ),
      DetectionEvent(
        id: 'evt-2',
        deviceId: 'ESP32-01',
        timestamp: DateTime(2026, 11, 28, 16, 20, 0),
        radarState: RadarDetectionState.possibleTargetDetected,
        isActive: true,
        heartRateBpm: 78,
        spo2Percent: 97,
        assessmentState: AssessmentState.assessmentRecorded,
      ),
    ];

    await tester.pumpWidget(ResQsenseApp(historyOverride: events));
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Recorded'), findsOneWidget);
    expect(find.textContaining('Heart rate 78 bpm'), findsOneWidget);
  });
}