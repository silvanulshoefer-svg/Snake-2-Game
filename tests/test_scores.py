"""SQLite tests using real files in temporary directories only."""

from contextlib import closing
from dataclasses import FrozenInstanceError
from datetime import datetime, timezone
from pathlib import Path
import sqlite3
from tempfile import TemporaryDirectory
import unittest

from snake_game.scores import Highscore, ScoreStore, ScoreStoreError


class ScoreStoreTests(unittest.TestCase):
    def setUp(self):
        self.directory = TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.path = Path(self.directory.name) / "nested" / "highscores.sqlite3"
        self.store = ScoreStore(self.path)

    def insert_row(self, name, score, created_at):
        with closing(sqlite3.connect(self.path)) as connection:
            with connection:
                connection.execute(
                    "INSERT INTO highscores (name, score, created_at) VALUES (?, ?, ?)",
                    (name, score, created_at),
                )

    def test_creates_directory_and_empty_database(self):
        self.assertTrue(self.path.is_file())
        self.assertEqual(self.store.top(), [])
        self.assertEqual(self.store.best(), 0)

    def test_saved_score_persists_in_new_store_instance(self):
        self.store.save("Robin", 12)
        other = ScoreStore(str(self.path))
        rows = other.top()
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0].name, "Robin")
        self.assertEqual(rows[0].score, 12)
        self.assertEqual(other.best(), 12)
        self.assertEqual(self.store.top(), rows)

    def test_timestamp_is_utc_with_microseconds(self):
        before = datetime.now(timezone.utc)
        self.store.save("Silvan", 4)
        after = datetime.now(timezone.utc)
        timestamp = self.store.top()[0].created_at
        parsed = datetime.fromisoformat(timestamp)
        self.assertEqual(parsed.tzinfo, timezone.utc)
        self.assertLessEqual(before, parsed)
        self.assertLessEqual(parsed, after)
        self.assertEqual(len(timestamp.split(".")[1].split("+")[0]), 6)

    def test_top_defaults_to_ten_sorted_by_score(self):
        for score in range(15):
            self.store.save(f"Player_{score}", score)
        self.assertEqual([row.score for row in self.store.top()], list(range(14, 4, -1)))
        self.assertEqual([row.score for row in self.store.top(3)], [14, 13, 12])
        self.assertEqual(len(self.store.top(20)), 15)
        self.assertEqual(self.store.best(), 14)

    def test_equal_scores_prefer_older_timestamp(self):
        self.insert_row("Newer", 10, "2026-10-22T15:00:00.000001+00:00")
        self.insert_row("Older", 10, "2026-10-21T15:00:00.000001+00:00")
        self.insert_row("Highest", 11, "2026-10-22T16:00:00.000001+00:00")
        self.assertEqual(
            [row.name for row in self.store.top()], ["Highest", "Older", "Newer"]
        )

    def test_identical_score_and_timestamp_keep_insertion_order(self):
        timestamp = "2026-10-22T15:00:00.000001+00:00"
        for name in ("First", "Second", "Third"):
            self.insert_row(name, 7, timestamp)
        for _ in range(3):
            self.assertEqual(
                [row.name for row in self.store.top()], ["First", "Second", "Third"]
            )

    def test_valid_names_are_trimmed_and_unicode_is_preserved(self):
        for name, expected in (
            ("  Robin Silvan  ", "Robin Silvan"),
            ("René-雪_42", "René-雪_42"),
            ("a" * 16, "a" * 16),
            ("_", "_"),
        ):
            with self.subTest(name=name):
                self.store.save(name, 0)
                self.assertIn(expected, [row.name for row in self.store.top()])

    def test_invalid_names_do_not_create_records(self):
        for name in (
            "", "   ", "a" * 17, "O'Neil", "Robin;SQL", "A/B", "Snake🐍",
            "Ro\nbin", "\tRobin", "Silvan\r", "Robin\x00", None, 123,
        ):
            with self.subTest(name=name):
                with self.assertRaises(ValueError):
                    self.store.save(name, 5)
        self.assertEqual(self.store.top(), [])

    def test_invalid_scores_do_not_create_records(self):
        for score in (-1, 1.5, "10", True, False, None, 2**63):
            with self.subTest(score=score):
                with self.assertRaises(ValueError):
                    self.store.save("Robin", score)
        self.assertEqual(self.store.top(), [])

    def test_zero_and_maximum_sqlite_integer_score_are_supported(self):
        self.store.save("Zero", 0)
        self.store.save("Maximum", 2**63 - 1)
        self.assertEqual(self.store.best(), 2**63 - 1)
        self.assertEqual([row.score for row in self.store.top()], [2**63 - 1, 0])

    def test_invalid_limits_raise_value_error(self):
        for limit in (0, -1, 1.5, True, "3", None, 2**63):
            with self.subTest(limit=limit):
                with self.assertRaises(ValueError):
                    self.store.top(limit)

    def test_result_dataclass_is_immutable(self):
        result = Highscore("Robin", 4, "2026-10-22T12:00:00.000000+00:00")
        with self.assertRaises(FrozenInstanceError):
            result.score = 100

    def test_connections_are_closed_after_operations(self):
        self.store.save("Robin", 3)
        self.store.top()
        self.store.best()
        moved = self.path.with_name("moved.sqlite3")
        self.path.rename(moved)
        self.assertEqual(ScoreStore(moved).best(), 3)

    def test_corrupt_database_is_reported_and_not_reset(self):
        corrupt_path = Path(self.directory.name) / "corrupt.sqlite3"
        original_bytes = b"This file is not a SQLite database."
        corrupt_path.write_bytes(original_bytes)
        with self.assertRaises(ScoreStoreError):
            ScoreStore(corrupt_path)
        self.assertEqual(corrupt_path.read_bytes(), original_bytes)

    def test_file_blocking_parent_directory_is_reported(self):
        blocker = Path(self.directory.name) / "file"
        blocker.write_text("keep me", encoding="utf-8")
        with self.assertRaises(ScoreStoreError):
            ScoreStore(blocker / "highscores.sqlite3")
        self.assertEqual(blocker.read_text(encoding="utf-8"), "keep me")

    def test_directory_as_database_path_is_reported(self):
        with self.assertRaises(ScoreStoreError):
            ScoreStore(self.path.parent)

    def test_read_and_write_failures_never_return_fake_scores(self):
        self.store.save("Robin", 5)
        self.path.write_bytes(b"Corrupted after initialisation")
        for operation in (
            self.store.top, self.store.best, lambda: self.store.save("Silvan", 8)
        ):
            with self.subTest(operation=operation):
                with self.assertRaises(ScoreStoreError):
                    operation()

    def test_locked_database_reports_error_and_recovers_after_unlock(self):
        self.store.save("Robin", 5)
        with closing(sqlite3.connect(self.path, isolation_level=None)) as connection:
            connection.execute("BEGIN EXCLUSIVE")
            try:
                for operation in (
                    self.store.top, self.store.best,
                    lambda: self.store.save("Silvan", 8),
                ):
                    with self.subTest(operation=operation):
                        with self.assertRaises(ScoreStoreError):
                            operation()
            finally:
                connection.rollback()
        self.assertEqual(self.store.best(), 5)
        self.store.save("Silvan", 8)
        self.assertEqual(self.store.best(), 8)


if __name__ == "__main__":
    unittest.main()
