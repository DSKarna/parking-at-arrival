"""Rebuild data/parking.sqlite from the original CSV using the standard library."""
import csv
import sqlite3
from contextlib import closing
from pathlib import Path

root = Path(__file__).resolve().parent.parent
source = root / "data" / "dataset.csv"
database = root / "data" / "parking.sqlite"

if database.exists():
    raise SystemExit("Move the existing data/parking.sqlite aside before rebuilding.")

with source.open(newline="", encoding="utf-8-sig") as file:
    readings = [
        (row["SystemCodeNumber"], int(row["Capacity"]),
         int(row["Occupancy"]), row["LastUpdated"])
        for row in csv.DictReader(file)
    ]

with closing(sqlite3.connect(database)) as connection, connection:
    connection.execute("""
        CREATE TABLE parking_readings (
            park_id TEXT NOT NULL,
            capacity INTEGER NOT NULL,
            occupied INTEGER NOT NULL,
            observed_at TEXT NOT NULL
        )
    """)
    connection.executemany("INSERT INTO parking_readings VALUES (?, ?, ?, ?)", readings)
    connection.executescript(
        (root / "analysis" / "01_prepare_views.sql").read_text(encoding="utf-8")
    )

print(f"Imported {len(readings):,} readings into {database.name}.")
