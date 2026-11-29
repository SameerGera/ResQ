import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/assessment_record.dart';
import '../models/detection_event.dart';
import 'history_codec.dart';
import 'history_store.dart';

/// Single application-level SQLite owner. Do not open from widgets.
final class SqliteHistoryStore implements HistoryStore {
  SqliteHistoryStore({this.databaseFileName = 'resqsense_history.db'});

  final String databaseFileName;
  Database? _db;

  @override
  bool get isReady => _db != null && _db!.isOpen;

  @override
  Future<void> open() async {
    if (isReady) {
      return;
    }
    final directory = await getDatabasesPath();
    final path = p.join(directory, databaseFileName);
    _db = await openDatabase(
      path,
      version: HistoryCodec.schemaVersion,
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE detections (
  id TEXT PRIMARY KEY NOT NULL,
  device_id TEXT NOT NULL,
  boot_id TEXT NOT NULL,
  episode INTEGER NOT NULL,
  observed_at_ms INTEGER NOT NULL,
  target INTEGER NOT NULL,
  moving_distance_cm INTEGER,
  stationary_distance_cm INTEGER,
  moving_energy INTEGER,
  stationary_energy INTEGER,
  generic_presence INTEGER CHECK (generic_presence = 1),
  generic_distance_cm INTEGER CHECK (generic_distance_cm BETWEEN 1 AND 65534)
)
''');
        await db.execute('''
CREATE TABLE assessments (
  id TEXT PRIMARY KEY NOT NULL,
  device_id TEXT NOT NULL,
  boot_id TEXT NOT NULL,
  contact_episode INTEGER NOT NULL,
  observed_at_ms INTEGER NOT NULL,
  contact INTEGER NOT NULL,
  measurement INTEGER NOT NULL,
  phase TEXT NOT NULL,
  completion TEXT NOT NULL,
  hr_bpm REAL,
  spo2 INTEGER,
  last_valid_at_ms INTEGER,
  unconfirmed_detection_id TEXT
)
''');
        await db.execute(
          'CREATE INDEX detections_observed ON detections(observed_at_ms, id)',
        );
        await db.execute(
          'CREATE INDEX assessments_observed ON assessments(observed_at_ms, id)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE detections ADD COLUMN generic_presence INTEGER '
            'CHECK (generic_presence = 1)',
          );
          await db.execute(
            'ALTER TABLE detections ADD COLUMN generic_distance_cm INTEGER '
            'CHECK (generic_distance_cm BETWEEN 1 AND 65534)',
          );
        }
      },
      onOpen: (db) async {
        // The previous process cannot still own an active assessment.
        await db.update(
          'assessments',
          {
            'phase': AssessmentPhase.staleUnavailable.name,
            'completion': AssessmentCompletion.interrupted.name,
          },
          where: 'completion = ?',
          whereArgs: [AssessmentCompletion.active.name],
        );
      },
    );
  }

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Database get _require {
    final db = _db;
    if (db == null || !db.isOpen) {
      throw StateError('history database is not open');
    }
    return db;
  }

  @override
  Future<void> upsertDetection(DetectionEvent event) async {
    await _require.insert(
      'detections',
      HistoryCodec.detectionToRow(event),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  @override
  Future<void> upsertAssessment(AssessmentRecord record) async {
    await _require.insert(
      'assessments',
      HistoryCodec.assessmentToRow(record),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<int> detectionCount() async {
    final rows = await _require.rawQuery(
      'SELECT COUNT(*) AS c FROM detections',
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  @override
  Future<int> assessmentCount() async {
    final rows = await _require.rawQuery(
      'SELECT COUNT(*) AS c FROM assessments',
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  @override
  Future<List<DetectionEvent>> detections({
    required int limit,
    required int offset,
  }) async {
    final rows = await _require.query(
      'detections',
      orderBy: 'observed_at_ms ASC, id ASC',
      limit: limit,
      offset: offset,
    );
    return rows.map(HistoryCodec.detectionFromRow).toList();
  }

  @override
  Future<List<AssessmentRecord>> assessments({
    required int limit,
    required int offset,
  }) async {
    final rows = await _require.query(
      'assessments',
      orderBy: 'observed_at_ms ASC, id ASC',
      limit: limit,
      offset: offset,
    );
    return rows.map(HistoryCodec.assessmentFromRow).toList();
  }
}
