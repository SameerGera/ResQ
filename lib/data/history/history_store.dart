import '../models/assessment_record.dart';
import '../models/detection_event.dart';

abstract class HistoryStore {
  Future<void> open();
  Future<void> close();
  bool get isReady;

  Future<void> upsertDetection(DetectionEvent event);
  Future<void> upsertAssessment(AssessmentRecord record);

  Future<int> detectionCount();
  Future<int> assessmentCount();

  Future<List<DetectionEvent>> detections({
    required int limit,
    required int offset,
  });
  Future<List<AssessmentRecord>> assessments({
    required int limit,
    required int offset,
  });
}
