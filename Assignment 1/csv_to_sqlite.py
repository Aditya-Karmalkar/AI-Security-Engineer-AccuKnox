"""Import a CSV containing name and email columns into a SQLite database."""

import argparse
import csv
import sqlite3
from pathlib import Path


def import_users(csv_path: Path, database: Path) -> tuple[int, int]:
    inserted_or_updated = 0
    skipped = 0

    with csv_path.open(newline="", encoding="utf-8-sig") as csv_file:
        reader = csv.DictReader(csv_file)
        required = {"name", "email"}
        if not reader.fieldnames or not required.issubset(reader.fieldnames):
            raise ValueError("CSV must contain 'name' and 'email' columns.")

        with sqlite3.connect(database) as connection:
            connection.execute("""
                CREATE TABLE IF NOT EXISTS users (
                    id INTEGER PRIMARY KEY,
                    name TEXT NOT NULL,
                    email TEXT NOT NULL UNIQUE
                )
            """)

            for row in reader:
                name = (row.get("name") or "").strip()
                email = (row.get("email") or "").strip().lower()
                if not name or not email:
                    skipped += 1
                    continue

                connection.execute("""
                    INSERT INTO users (name, email)
                    VALUES (?, ?)
                    ON CONFLICT(email) DO UPDATE SET name = excluded.name
                """, (name, email))
                inserted_or_updated += 1

    return inserted_or_updated, skipped


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv_file", type=Path, help="CSV with name and email columns")
    parser.add_argument("--database", type=Path, default=Path("users.db"))
    args = parser.parse_args()

    count, skipped = import_users(args.csv_file, args.database)
    print(f"Imported or updated {count} user rows; skipped {skipped} incomplete rows.")
    print(f"Database: {args.database.resolve()}")


if __name__ == "__main__":
    main()
