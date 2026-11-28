import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/data/models/assessment_record.dart';
import 'package:resqsense/data/models/rescue_state.dart' as backend;
import 'package:resqsense/frontend/contracts/backend_presentation.dart';
import 'package:resqsense/frontend/contracts/presentation_state.dart' as view;

void main() {
  final endpoint = Uri.parse('http://192.168.4.1/telemetry');

  test('recovering permits disconnect and retains only historical vitals', () {
    final measuredAt = DateTime.utc(2026, 11, 28);
    final state = presentRescueState(
      backend.RescueState(
        connection: backend.ConnectionPhase.recovering,
        endpoint: endpoint,
        monitoringActive: true,
        assessmentPhase: AssessmentPhase.validMeasurement,
        vitalsFresh: true,
        lastVitalsValidAtMs: 100,
        liveHeartRateBpm: 73.2,
        liveSpo2Percent: 98,
        historicalHeartRateBpm: 73.2,
        historicalSpo2Percent: 98,
        historicalMeasuredAt: measuredAt,
      ),
    );
    expect(state.connectionState, view.ConnectionStatus.reconnecting);
    expect(state.canConnect, isFalse);
    expect(state.canDisconnect, isTrue);
    expect(state.opticalStreamFreshness, view.StreamFreshness.stale);
    expect(state.vitalReading.heartRateBpm, isNull);
    expect(state.vitalReading.spo2Percent, isNull);
    expect(state.historicalVitals.timestamp, measuredAt);
    expect(state.historicalVitals.heartRateBpm, 73.2);
  });

  test(
    'unavailable radar does not suppress an independent optical reading',
    () {
      final state = presentRescueState(
        backend.RescueState(
          connection: backend.ConnectionPhase.ready,
          endpoint: endpoint,
          assessmentPhase: AssessmentPhase.validMeasurement,
          vitalsFresh: true,
          liveHeartRateBpm: 72.5,
        ),
      );
      expect(
        state.radarReading.detectionState,
        view.RadarDetectionState.unavailable,
      );
      expect(state.vitalReading.heartRateBpm, 72.5);
      expect(state.vitalReading.spo2Percent, isNull);
    },
  );

  test('disconnected input without optical data is unavailable', () {
    final state = presentRescueState(
      backend.RescueState(
        connection: backend.ConnectionPhase.disconnected,
        endpoint: endpoint,
      ),
    );
    expect(state.opticalContactState, view.OpticalContactState.unavailable);
    expect(state.vitalReading.heartRateBpm, isNull);
    expect(state.canConnect, isTrue);
    expect(state.canDisconnect, isFalse);
  });
}
