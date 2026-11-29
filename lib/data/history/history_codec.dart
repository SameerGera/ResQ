import '../models/assessment_record.dart';
import '../models/detection_event.dart';
import '../models/sensor_packets.dart';

abstract final class HistoryCodec {
  static const schemaVersion = 2;

  static Map<String, Object?> detectionToRow(DetectionEvent event) {
    return {
      'id': event.id,
      'device_id': event.deviceId,
      'boot_id': event.bootIdentifier,
      'episode': event.episode,
      'observed_at_ms': event.observedAt.millisecondsSinceEpoch,
      'target': event.target.wireValue,
      'moving_distance_cm': event.movingDistanceCm,
      'stationary_distance_cm': event.stationaryDistanceCm,
      'moving_energy': event.movingEnergy,
      'stationary_energy': event.stationaryEnergy,
      'generic_presence': event.genericPresence == true ? 1 : null,
      'generic_distance_cm': event.genericPresence == true
          ? event.genericDistanceCm
          : null,
    };
  }

  static DetectionEvent detectionFromRow(Map<String, Object?> row) {
    return DetectionEvent(
      id: row['id']! as String,
      deviceId: row['device_id']! as String,
      bootIdentifier: row['boot_id']! as String,
      episode: row['episode']! as int,
      observedAt: DateTime.fromMillisecondsSinceEpoch(
        row['observed_at_ms']! as int,
      ),
      target:
          TargetState.fromWire(row['target']! as int) ?? TargetState.unknown,
      movingDistanceCm: row['moving_distance_cm'] as int?,
      stationaryDistanceCm: row['stationary_distance_cm'] as int?,
      movingEnergy: row['moving_energy'] as int?,
      stationaryEnergy: row['stationary_energy'] as int?,
      genericPresence: row['generic_presence'] == 1 ? true : null,
      genericDistanceCm: row['generic_presence'] == 1
          ? row['generic_distance_cm'] as int?
          : null,
    );
  }

  static Map<String, Object?> assessmentToRow(AssessmentRecord record) {
    return {
      'id': record.id,
      'device_id': record.deviceId,
      'boot_id': record.bootIdentifier,
      'contact_episode': record.contactEpisode,
      'observed_at_ms': record.observedAt.millisecondsSinceEpoch,
      'contact': record.contact.wireValue,
      'measurement': record.measurement.wireValue,
      'phase': record.phase.name,
      'completion': record.completion.name,
      'hr_bpm': record.latestValidHeartRateBpm,
      'spo2': record.latestValidSpo2Percent,
      'last_valid_at_ms': record.lastValidMeasurementAt?.millisecondsSinceEpoch,
      'unconfirmed_detection_id': record.unconfirmedDetectionEventId,
    };
  }

  static AssessmentRecord assessmentFromRow(Map<String, Object?> row) {
    return AssessmentRecord(
      id: row['id']! as String,
      deviceId: row['device_id']! as String,
      bootIdentifier: row['boot_id']! as String,
      contactEpisode: row['contact_episode']! as int,
      observedAt: DateTime.fromMillisecondsSinceEpoch(
        row['observed_at_ms']! as int,
      ),
      contact:
          OpticalContactState.fromWire(row['contact']! as int) ??
          OpticalContactState.unknown,
      measurement:
          MeasurementStatus.fromWire(row['measurement']! as int) ??
          MeasurementStatus.unknown,
      phase: AssessmentPhase.values.byName(row['phase']! as String),
      completion: AssessmentCompletion.values.byName(
        row['completion']! as String,
      ),
      latestValidHeartRateBpm: (row['hr_bpm'] as num?)?.toDouble(),
      latestValidSpo2Percent: row['spo2'] as int?,
      lastValidMeasurementAt: row['last_valid_at_ms'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              row['last_valid_at_ms']! as int,
            ),
      unconfirmedDetectionEventId: row['unconfirmed_detection_id'] as String?,
    );
  }

  static bool shouldPersistAssessment({
    required AssessmentRecord? previous,
    required AssessmentRecord current,
  }) {
    if (previous == null || previous.id != current.id) {
      return true;
    }
    if (previous.completion != current.completion) {
      return true;
    }
    if (previous.phase != current.phase ||
        previous.contact != current.contact ||
        previous.measurement != current.measurement ||
        previous.latestValidHeartRateBpm != current.latestValidHeartRateBpm ||
        previous.latestValidSpo2Percent != current.latestValidSpo2Percent) {
      return true;
    }
    final sampledAt = current.lastValidMeasurementAt;
    final previousSample = previous.lastValidMeasurementAt;
    return sampledAt != null &&
        (previousSample == null ||
            sampledAt.difference(previousSample) >= const Duration(seconds: 5));
  }

  static int compareObserved(DateTime a, String idA, DateTime b, String idB) {
    final time = a.compareTo(b);
    if (time != 0) {
      return time;
    }
    return idA.compareTo(idB);
  }
}
