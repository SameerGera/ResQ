import 'package:flutter/foundation.dart';

import 'sensor_packets.dart';

enum AssessmentPhase {
  noContact,
  contactCandidate,
  acquiring,
  validMeasurement,
  poorSignal,
  sensorError,
  staleUnavailable,
  contactEnded,
}

enum AssessmentCompletion { none, active, completed, interrupted }

@immutable
final class AssessmentRecord {
  const AssessmentRecord({
    required this.id,
    required this.deviceId,
    required this.bootIdentifier,
    required this.contactEpisode,
    required this.observedAt,
    required this.contact,
    required this.measurement,
    required this.phase,
    required this.completion,
    this.latestValidHeartRateBpm,
    this.latestValidSpo2Percent,
    this.lastValidMeasurementAt,
    this.unconfirmedDetectionEventId,
  });

  final String id;
  final String deviceId;
  final String bootIdentifier;
  final int contactEpisode;
  final DateTime observedAt;
  final OpticalContactState contact;
  final MeasurementStatus measurement;
  final AssessmentPhase phase;
  final AssessmentCompletion completion;
  final double? latestValidHeartRateBpm;
  final int? latestValidSpo2Percent;
  final DateTime? lastValidMeasurementAt;
  final String? unconfirmedDetectionEventId;

  AssessmentRecord copyWith({
    DateTime? observedAt,
    OpticalContactState? contact,
    MeasurementStatus? measurement,
    AssessmentPhase? phase,
    AssessmentCompletion? completion,
    double? latestValidHeartRateBpm,
    int? latestValidSpo2Percent,
    DateTime? lastValidMeasurementAt,
    String? unconfirmedDetectionEventId,
    bool clearUnconfirmedDetection = false,
  }) {
    return AssessmentRecord(
      id: id,
      deviceId: deviceId,
      bootIdentifier: bootIdentifier,
      contactEpisode: contactEpisode,
      observedAt: observedAt ?? this.observedAt,
      contact: contact ?? this.contact,
      measurement: measurement ?? this.measurement,
      phase: phase ?? this.phase,
      completion: completion ?? this.completion,
      latestValidHeartRateBpm:
          latestValidHeartRateBpm ?? this.latestValidHeartRateBpm,
      latestValidSpo2Percent:
          latestValidSpo2Percent ?? this.latestValidSpo2Percent,
      lastValidMeasurementAt:
          lastValidMeasurementAt ?? this.lastValidMeasurementAt,
      unconfirmedDetectionEventId: clearUnconfirmedDetection
          ? null
          : (unconfirmedDetectionEventId ?? this.unconfirmedDetectionEventId),
    );
  }
}

@immutable
final class AssessmentProcessResult {
  const AssessmentProcessResult({
    required this.phase,
    required this.records,
    this.active,
    this.latest,
    this.liveHeartRateBpm,
    this.liveSpo2Percent,
    this.historicalHeartRateBpm,
    this.historicalSpo2Percent,
    this.historicalMeasuredAt,
    this.interrupted,
  });

  final AssessmentPhase phase;
  final AssessmentRecord? active;
  final AssessmentRecord? latest;
  final List<AssessmentRecord> records;
  final double? liveHeartRateBpm;
  final int? liveSpo2Percent;
  final double? historicalHeartRateBpm;
  final int? historicalSpo2Percent;
  final DateTime? historicalMeasuredAt;
  final AssessmentRecord? interrupted;
}
