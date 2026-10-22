"""Persist local highscores in SQLite without keeping a connection open."""

from contextlib import closing, contextmanager
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
import sqlite3
from typing import Iterator


@dataclass(frozen=True)
class Highscore:
    name: str
    score: int
    created_at: str


class ScoreStoreError(Exception):
    """A highscore could not be stored or read; existing data is preserved."""


class ScoreStore:
    """Open and close one short-lived SQLite connection for each operation."""

    MAX_SCORE = 2**63 - 1

    def __init__(self, path: Path | str) -> None:
        self.path = Path(path)
        try:
            self.path.parent.mkdir(parents=True, exist_ok=True)
        except OSError as error:
            raise ScoreStoreError(
                "Der Ordner für die Highscores konnte nicht erstellt werden."
            ) from error
        with self._connection() as connection:
            connection.execute(
                """
                CREATE TABLE IF NOT EXISTS highscores (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 16),
                    score INTEGER NOT NULL CHECK(score >= 0),
                    created_at TEXT NOT NULL
                )
                """
            )

    @contextmanager
    def _connection(self) -> Iterator[sqlite3.Connection]:
        try:
            # A connection context commits/rolls back, but does not close itself.
            with closing(sqlite3.connect(self.path, timeout=1)) as connection:
                with connection:
                    yield connection
        except (sqlite3.Error, OSError) as error:
            raise ScoreStoreError(
                "Die Highscore-Datenbank ist nicht verfügbar. "
                "Vorhandene Daten wurden nicht zurückgesetzt."
            ) from error

    @staticmethod
    def _validated_name(name: str) -> str:
        if not isinstance(name, str):
            raise ValueError("Der Spielername muss Text sein.")
        # Only actual spaces may be trimmed; tabs/newlines remain invalid.
        name = name.strip(" ")
        if not 1 <= len(name) <= 16:
            raise ValueError("Der Spielername muss 1 bis 16 Zeichen enthalten.")
        if any(not (character.isalnum() or character in " _-") for character in name):
            raise ValueError(
                "Der Spielername darf nur Buchstaben, Zahlen, Leerzeichen, "
                "Unterstriche und Bindestriche enthalten."
            )
        return name

    def save(self, name: str, score: int) -> None:
        name = self._validated_name(name)
        if not isinstance(score, int) or isinstance(score, bool) or score < 0:
            raise ValueError("Der Punktestand muss eine nichtnegative ganze Zahl sein.")
        if score > self.MAX_SCORE:
            raise ValueError(f"Der Punktestand darf höchstens {self.MAX_SCORE} betragen.")
        created_at = datetime.now(timezone.utc).isoformat(timespec="microseconds")
        with self._connection() as connection:
            connection.execute(
                "INSERT INTO highscores (name, score, created_at) VALUES (?, ?, ?)",
                (name, score, created_at),
            )

    def top(self, limit: int = 10) -> list[Highscore]:
        if not isinstance(limit, int) or isinstance(limit, bool) or limit < 1:
            raise ValueError("Die Anzahl der Highscores muss eine positive ganze Zahl sein.")
        if limit > self.MAX_SCORE:
            raise ValueError("Die angeforderte Anzahl der Highscores ist zu gross.")
        with self._connection() as connection:
            rows = connection.execute(
                "SELECT name, score, created_at FROM highscores "
                "ORDER BY score DESC, created_at ASC, id ASC LIMIT ?",
                (limit,),
            ).fetchall()
        return [Highscore(name, score, created_at) for name, score, created_at in rows]

    def best(self) -> int:
        with self._connection() as connection:
            score = connection.execute("SELECT MAX(score) FROM highscores").fetchone()[0]
        return score if score is not None else 0
