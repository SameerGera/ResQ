import '../models/assessment_record.dart';
import '../models/detection_event.dart';
import 'history_codec.dart';
import 'history_store.dart';

final class MemoryHistoryStore implements HistoryStore {
  final Map<String, DetectionEvent> _detections = {};
  final Map<String, AssessmentRecord> _assessments = {};
  bool _ready = false;

  @override
  bool get isReady => _ready;

  @override
  Future<void> open() async {
    _ready = true;
  }

  @override
  Future<void> close() async {
    _ready = false;
  }

  @override
  Future<void> upsertDetection(DetectionEvent event) async {
    _detections.putIfAbsent(event.id, () => event);
  }

  @override
  Future<void> upsertAssessment(AssessmentRecord record) async {
    _assessments[record.id] = record;
  }

  @override
  Future<int> detectionCount() async => _detections.length;

  @override
  Future<int> assessmentCount() async => _assessments.length;

  @override
  Future<List<DetectionEvent>> detections({
    required int limit,
    required int offset,
  }) async {
    final items = _detections.values.toList()
      ..sort(
        (a, b) => HistoryCodec.compareObserved(
          a.observedAt,
          a.id,
          b.observedAt,
          b.id,
        ),
      );
    return items.skip(offset).take(limit).toList();
  }

  @override
  Future<List<AssessmentRecord>> assessments({
    required int limit,
    required int offset,
  }) async {
    final items = _assessments.values.toList()
      ..sort(
        (a, b) => HistoryCodec.compareObserved(
          a.observedAt,
          a.id,
          b.observedAt,
          b.id,
        ),
      );
    return items.skip(offset).take(limit).toList();
  }
}

final class FailingHistoryStore implements HistoryStore {
  @override
  bool get isReady => false;

  @override
  Future<void> open() async {
    throw StateError('history unavailable');
  }

  @override
  Future<void> close() async {}

  @override
  Future<void> upsertDetection(DetectionEvent event) async {
    throw StateError('history write failed');
  }

  @override
  Future<void> upsertAssessment(AssessmentRecord record) async {
    throw StateError('history write failed');
  }

  @override
  Future<int> detectionCount() async => 0;

  @override
  Future<int> assessmentCount() async => 0;

  @override
  Future<List<DetectionEvent>> detections({
    required int limit,
    required int offset,
  }) async => const [];

  @override
  Future<List<AssessmentRecord>> assessments({
    required int limit,
    required int offset,
  }) async => const [];
}
