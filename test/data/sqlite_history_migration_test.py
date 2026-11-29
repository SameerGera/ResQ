"""Exercise the production migration SQL with SQLite, without a device plugin."""

import pathlib
import re
import sqlite3
import unittest


class HistoryMigrationTest(unittest.TestCase):
    def test_v1_rows_and_duplicate_protection_survive_v2(self):
        repo = pathlib.Path(__file__).resolve().parents[2]
        source = (repo / "lib/data/history/sqlite_history_store.dart").read_text(
            encoding="utf-8"
        )
        upgrade = source.split("onUpgrade:", 1)[1].split("onOpen:", 1)[0]
        statements = [
            first + second
            for first, second in re.findall(
                r"'(ALTER TABLE detections [^']+)'\s*'([^']+)'", upgrade
            )
        ]
        self.assertEqual(len(statements), 2)

        db = sqlite3.connect(":memory:")
        self.addCleanup(db.close)
        db.executescript("""
            CREATE TABLE detections (
              id TEXT PRIMARY KEY NOT NULL, device_id TEXT NOT NULL,
              boot_id TEXT NOT NULL, episode INTEGER NOT NULL,
              observed_at_ms INTEGER NOT NULL, target INTEGER NOT NULL,
              moving_distance_cm INTEGER, stationary_distance_cm INTEGER,
              moving_energy INTEGER, stationary_energy INTEGER
            );
            CREATE INDEX detections_observed ON detections(observed_at_ms, id);
            CREATE TABLE assessments (id TEXT PRIMARY KEY);
            INSERT INTO assessments VALUES ('prior-assessment');
            INSERT INTO detections VALUES
              ('prior-typed', 'probe', 'boot', 1, 100, 1, 72, NULL, 15, NULL),
              ('prior-unknown', 'probe', 'boot', 2, 110, 255, NULL, NULL, NULL, NULL);
        """)
        db.execute("BEGIN")
        with db:
            for statement in statements:
                db.execute(statement)
        self.assertEqual(
            db.execute("""
                SELECT id, target, moving_distance_cm, generic_presence,
                       generic_distance_cm FROM detections ORDER BY observed_at_ms, id
            """).fetchall(),
            [("prior-typed", 1, 72, None, None),
             ("prior-unknown", 255, None, None, None)],
        )
        insert = """
            INSERT OR IGNORE INTO detections
              (id, device_id, boot_id, episode, observed_at_ms, target,
               generic_presence, generic_distance_cm)
            VALUES ('generic', 'probe', 'boot', 3, 120, 255, 1, ?)
        """
        db.execute(insert, (159,))
        db.execute(insert, (146,))
        self.assertEqual(db.execute("""
            SELECT id, generic_distance_cm, moving_distance_cm FROM detections
            ORDER BY observed_at_ms, id LIMIT 2 OFFSET 1
        """).fetchall(), [("prior-unknown", None, None), ("generic", 159, None)])
        self.assertEqual(db.execute("SELECT id FROM assessments").fetchone(), ("prior-assessment",))
        self.assertIsNotNone(db.execute("""
            SELECT name FROM sqlite_master WHERE name = 'detections_observed'
        """).fetchone())


if __name__ == "__main__":
    unittest.main()
