import '../data/models/assessment_record.dart';
import '../data/models/rescue_state.dart';
import '../data/models/sensor_packets.dart';

/// Firmware-owned contact episodes. Does not infer contact from BPM/SpO2.
final class AssessmentEngine {
  AssessmentEngine({this.capacity = 100});

  final int capacity;
  final List<AssessmentRecord> _records = [];
  String? _activeId;

  List<AssessmentRecord> get records => List.unmodifiable(_records);
  AssessmentRecord? get latest => _records.isEmpty ? null : _records.last;
  AssessmentRecord? get active {
    if (_activeId == null) {
      return null;
    }
    for (final record in _records) {
      if (record.id == _activeId) {
        return record;
      }
    }
    return null;
  }

  AssessmentProcessResult evaluate({
    required bool monitoringActive,
    required ConnectionPhase connection,
    required String? deviceId,
    required String? bootIdentifier,
    required bool vitalsFresh,
    required VitalPacket? vitals,
    required bool fromLiveNotification,
    String? unconfirmedDetectionEventId,
    DateTime? now,
  }) {
    final observed = now ?? DateTime.now();
    if (!monitoringActive || connection != ConnectionPhase.ready) {
      return _snapshot(AssessmentPhase.staleUnavailable, live: false);
    }
    if (!vitalsFresh || vitals == null) {
      return _snapshot(AssessmentPhase.staleUnavailable, live: false);
    }
    if (!fromLiveNotification && _activeId == null && _records.isEmpty) {
      return _snapshot(AssessmentPhase.noContact, live: false);
    }

    final packet = vitals;
    final phase = _phase(packet);
    final canIdentify =
        deviceId != null &&
        deviceId.isNotEmpty &&
        bootIdentifier != null &&
        bootIdentifier.isNotEmpty;

    if (packet.contact == OpticalContactState.confirmed && canIdentify) {
      final key = '$deviceId|$bootIdentifier|${packet.contactEpisode}';
      var record = _byId(key);
      if (record == null) {
        record = AssessmentRecord(
          id: key,
          deviceId: deviceId,
          bootIdentifier: bootIdentifier,
          contactEpisode: packet.contactEpisode,
          observedAt: observed,
          contact: packet.contact,
          measurement: packet.status,
          phase: phase,
          completion: AssessmentCompletion.active,
          unconfirmedDetectionEventId: unconfirmedDetectionEventId,
        );
        _records.add(record);
        while (_records.length > capacity) {
          final removed = _records.removeAt(0);
          if (removed.id == _activeId) {
            _activeId = null;
          }
        }
      }
      _activeId = key;
      record = _applyMeasurement(record, packet, phase, observed);
      _replace(record);
    } else if (packet.contact == OpticalContactState.noContact &&
        _activeId != null) {
      final current = active;
      if (current != null) {
        _replace(
          current.copyWith(
            observedAt: observed,
            contact: packet.contact,
            measurement: packet.status,
            phase: AssessmentPhase.contactEnded,
            completion: AssessmentCompletion.completed,
          ),
        );
      }
      _activeId = null;
    }

    final live = phase == AssessmentPhase.validMeasurement;
    final hr = live && packet.heartRateValid ? packet.heartRateBpm : null;
    final spo2 = live && packet.spo2Valid ? packet.spo2Percent : null;
    final current = active ?? latest;
    return AssessmentProcessResult(
      phase:
          phase == AssessmentPhase.noContact &&
              current?.completion == AssessmentCompletion.completed
          ? AssessmentPhase.contactEnded
          : phase,
      active: active,
      latest: latest,
      records: records,
      liveHeartRateBpm: hr,
      liveSpo2Percent: spo2,
      historicalHeartRateBpm: current?.latestValidHeartRateBpm,
      historicalSpo2Percent: current?.latestValidSpo2Percent,
      historicalMeasuredAt: current?.lastValidMeasurementAt,
    );
  }

  AssessmentPhase _phase(VitalPacket packet) {
    if (packet.status == MeasurementStatus.sensorError) {
      return AssessmentPhase.sensorError;
    }
    switch (packet.contact) {
      case OpticalContactState.noContact:
        return _activeId == null
            ? AssessmentPhase.noContact
            : AssessmentPhase.contactEnded;
      case OpticalContactState.candidate:
        return AssessmentPhase.contactCandidate;
      case OpticalContactState.unknown:
        return AssessmentPhase.staleUnavailable;
      case OpticalContactState.confirmed:
        switch (packet.status) {
          case MeasurementStatus.acquiring:
            return AssessmentPhase.acquiring;
          case MeasurementStatus.valid:
            return AssessmentPhase.validMeasurement;
          case MeasurementStatus.poorSignal:
            return AssessmentPhase.poorSignal;
          case MeasurementStatus.sensorError:
            return AssessmentPhase.sensorError;
          case MeasurementStatus.contactCandidate:
            return AssessmentPhase.contactCandidate;
          case MeasurementStatus.noContact:
            return AssessmentPhase.acquiring;
          case MeasurementStatus.unknown:
            return AssessmentPhase.staleUnavailable;
        }
    }
  }

  AssessmentRecord _applyMeasurement(
    AssessmentRecord record,
    VitalPacket packet,
    AssessmentPhase phase,
    DateTime observed,
  ) {
    var next = record.copyWith(
      observedAt: observed,
      contact: packet.contact,
      measurement: packet.status,
      phase: phase,
      completion: AssessmentCompletion.active,
    );
    if (phase == AssessmentPhase.validMeasurement) {
      final hr = packet.heartRateValid ? packet.heartRateBpm : null;
      final spo2 = packet.spo2Valid ? packet.spo2Percent : null;
      if (hr != null || spo2 != null) {
        next = AssessmentRecord(
          id: next.id,
          deviceId: next.deviceId,
          bootIdentifier: next.bootIdentifier,
          contactEpisode: next.contactEpisode,
          observedAt: observed,
          contact: packet.contact,
          measurement: packet.status,
          phase: phase,
          completion: AssessmentCompletion.active,
          latestValidHeartRateBpm: hr ?? next.latestValidHeartRateBpm,
          latestValidSpo2Percent: spo2 ?? next.latestValidSpo2Percent,
          lastValidMeasurementAt: observed,
          unconfirmedDetectionEventId: next.unconfirmedDetectionEventId,
        );
      }
    }
    return next;
  }

  AssessmentRecord? _byId(String id) {
    for (final record in _records) {
      if (record.id == id) {
        return record;
      }
    }
    return null;
  }

  void _replace(AssessmentRecord record) {
    final index = _records.indexWhere((item) => item.id == record.id);
    if (index >= 0) {
      _records[index] = record;
    } else {
      _records.add(record);
    }
  }

  /// Restore records as history. Does not resume a live assessment.
  void hydrate(Iterable<AssessmentRecord> records) {
    for (final record in records) {
      final index = _records.indexWhere((item) => item.id == record.id);
      if (index >= 0) {
        _records[index] = record;
      } else {
        _records.add(record);
      }
    }
    _records.sort(
      (a, b) => a.observedAt == b.observedAt
          ? a.id.compareTo(b.id)
          : a.observedAt.compareTo(b.observedAt),
    );
    while (_records.length > capacity) {
      _records.removeAt(0);
    }
  }

  AssessmentProcessResult _snapshot(
    AssessmentPhase phase, {
    required bool live,
  }) {
    final current = active ?? latest;
    return AssessmentProcessResult(
      phase: phase,
      active: active,
      latest: latest,
      records: records,
      liveHeartRateBpm: live ? current?.latestValidHeartRateBpm : null,
      liveSpo2Percent: live ? current?.latestValidSpo2Percent : null,
      historicalHeartRateBpm: current?.latestValidHeartRateBpm,
      historicalSpo2Percent: current?.latestValidSpo2Percent,
      historicalMeasuredAt: current?.lastValidMeasurementAt,
    );
  }
}
