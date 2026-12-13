import csv
import io
from concurrent.futures import ThreadPoolExecutor
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

from diagnosticsd.storage import HISTORY_HEADER, History


class HistoryTests(unittest.TestCase):
    def test_creates_stable_header_and_empty_missing_values(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "history.csv"
            history = History(path)
            history.append({"cpu_percent": 12.5})
            stream = io.StringIO()
            history.export(stream)
            rows = list(csv.DictReader(io.StringIO(stream.getvalue())))
            self.assertEqual(tuple(rows[0]), HISTORY_HEADER)
            self.assertEqual(rows[0]["cpu_percent"], "12.5")
            self.assertEqual(rows[0]["gpu_percent"], "")

    def test_prunes_by_age_and_row_limit(self):
        with tempfile.TemporaryDirectory() as directory:
            history = History(Path(directory) / "history.csv", max_age_days=30, max_rows=3)
            now = datetime.now(timezone.utc)
            history.append({"cpu_percent": 1}, now - timedelta(days=31))
            for value in range(4):
                history.append({"cpu_percent": value}, now + timedelta(seconds=value))
            rows = history.read()
            self.assertEqual(len(rows), 3)
            self.assertEqual([row["cpu_percent"] for row in rows], ["1", "2", "3"])




class MigrationTests(unittest.TestCase):
    def test_import_once_and_concurrent_reads(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "history.csv"
            original = f"timestamp,cpu_percent\n{datetime.now(timezone.utc).isoformat()},0\n"
            path.write_text(original)
            history = History(path)
            self.assertEqual(History(history.path).read()[0]["cpu_percent"], "0")
            with ThreadPoolExecutor(4) as pool:
                tasks = [pool.submit(history.append, {"ram_percent": n}) if n % 2
                         else pool.submit(history.read, 1) for n in range(20)]
                for task in tasks:
                    task.result()
            self.assertEqual(len(history.read()), 11)
            self.assertEqual(path.read_text(), original)


if __name__ == "__main__":
    unittest.main()
