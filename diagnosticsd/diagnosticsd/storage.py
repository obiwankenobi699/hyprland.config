from __future__ import annotations

import csv
import sqlite3
from contextlib import closing
from datetime import datetime, timedelta, timezone
from pathlib import Path


HISTORY_HEADER = (
    "timestamp", "cpu_percent", "ram_percent", "gpu_percent", "cpu_temp", "gpu_temp",
    "battery_charge", "battery_health", "battery_cycles", "disk_usage", "nvme_temp",
    "overall_health",
)


class History:
    """Keep the legacy string-valued API while inserting one sample at a time."""

    def __init__(self, path: Path, max_age_days: int = 30, max_rows: int = 50_000):
        legacy = path.with_suffix(".csv")
        self.path = path.with_suffix(".sqlite3") if path == legacy else path
        self.path.parent.mkdir(parents=True, exist_ok=True)
        if not self.path.exists():
            self.path.touch(mode=0o600, exist_ok=True)
        self.max_age = timedelta(days=max_age_days)
        self.max_rows = max_rows
        self.insert = f"INSERT INTO history ({','.join(HISTORY_HEADER)}) VALUES ({','.join('?' for _ in HISTORY_HEADER)})"
        with closing(sqlite3.connect(self.path)) as db, db:
            db.execute("BEGIN IMMEDIATE")
            if db.execute("PRAGMA user_version").fetchone()[0]:
                return
            columns = ", ".join(f"{key} TEXT NOT NULL" for key in HISTORY_HEADER)
            db.execute(f"CREATE TABLE history (id INTEGER PRIMARY KEY, {columns})")
            db.execute("CREATE INDEX sample_time ON history(timestamp)")
            if legacy.exists() and legacy.stat().st_size:
                with legacy.open(newline="") as handle:
                    reader = csv.DictReader(handle)
                    if "timestamp" not in (reader.fieldnames or []):
                        raise ValueError(f"Missing timestamp column in {legacy}")
                    for row in reader:
                        try:
                            stamp = datetime.fromisoformat(row["timestamp"])
                        except (TypeError, ValueError):
                            continue
                        db.execute(self.insert, self._values(row, stamp))
            self._prune(db, datetime.now(timezone.utc))
            db.execute("PRAGMA user_version = 1")

    @staticmethod
    def _values(values, stamp):
        return [stamp.astimezone(timezone.utc).isoformat(timespec="seconds")] + [
            "" if values.get(key) is None else str(values[key]) for key in HISTORY_HEADER[1:]
        ]

    def _prune(self, db, stamp):
        cutoff = (stamp.astimezone(timezone.utc) - self.max_age).isoformat(timespec="seconds")
        db.execute("DELETE FROM history WHERE timestamp < ?", (cutoff,))
        db.execute("DELETE FROM history WHERE id <= (SELECT max(id) FROM history) - ?", (self.max_rows,))

    def append(self, values: dict, now: datetime | None = None) -> None:
        stamp = now or datetime.now(timezone.utc)
        with closing(sqlite3.connect(self.path)) as db, db:
            db.execute(self.insert, self._values(values, stamp))
            self._prune(db, stamp)

    def read(self, limit: int | None = None) -> list[dict]:
        with closing(sqlite3.connect(self.path)) as db:
            rows = db.execute(f"SELECT {','.join(HISTORY_HEADER)} FROM history ORDER BY id DESC LIMIT ?",
                              (limit if limit is not None else self.max_rows,)).fetchall()
        return [dict(zip(HISTORY_HEADER, row)) for row in reversed(rows)]

    def export(self, stream) -> None:
        writer = csv.DictWriter(stream, fieldnames=HISTORY_HEADER)
        writer.writeheader()
        writer.writerows(self.read())
