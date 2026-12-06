"""Small SQLite store for the short history used by the reality miner."""

from __future__ import annotations

import os
import re
import sqlite3
from pathlib import Path


def database_path() -> Path:
    configured_path = os.getenv("MEMORY_DB_PATH", "./data/beforeyou.sqlite3")
    return Path(configured_path).expanduser().resolve()


def _connect() -> sqlite3.Connection:
    path = database_path()
    path.parent.mkdir(parents=True, exist_ok=True)
    connection = sqlite3.connect(path, timeout=10)
    connection.row_factory = sqlite3.Row
    return connection


def initialize_database() -> None:
    """Create the tables if this is the first time the app has started."""
    with _connect() as connection:
        connection.execute("PRAGMA journal_mode = WAL")
        connection.execute("""
            CREATE TABLE IF NOT EXISTS reality_memory (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                query TEXT NOT NULL,
                core_truth TEXT NOT NULL,
                created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
                UNIQUE(query COLLATE NOCASE)
            )
        """)
        connection.execute("""
            CREATE TABLE IF NOT EXISTS outcomes (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                decision TEXT NOT NULL,
                result TEXT NOT NULL,
                score INTEGER NOT NULL CHECK (score BETWEEN 1 AND 10),
                category TEXT NOT NULL,
                created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now'))
            )
        """)


def save_memory(query: str, core_truth: str) -> None:
    """Keep one memory per query and cap the table at the latest 100 entries."""
    with _connect() as connection:
        connection.execute(
            "INSERT OR IGNORE INTO reality_memory (query, core_truth) VALUES (?, ?)",
            (query, core_truth),
        )
        connection.execute("""
            DELETE FROM reality_memory
            WHERE id NOT IN (
                SELECT id FROM reality_memory ORDER BY id DESC LIMIT 100
            )
        """)


def find_memory_context(query: str) -> str:
    """Return up to five older notes that share a meaningful query word."""
    keywords = list(dict.fromkeys(re.findall(r"[a-z0-9]{4,}", query.lower())))
    if not keywords:
        return "No direct historical parallels in memory."

    conditions = " OR ".join("lower(query) LIKE ?" for _ in keywords)
    parameters = [f"%{keyword}%" for keyword in keywords]

    with _connect() as connection:
        rows = connection.execute(
            f"SELECT query, core_truth FROM reality_memory WHERE {conditions} "
            "ORDER BY id DESC LIMIT 5",
            parameters,
        ).fetchall()

    if not rows:
        return "No direct historical parallels in memory."

    return "\n".join(
        f"[Earlier decision: {row['query']}] {row['core_truth']}"
        for row in reversed(rows)
    )


def save_outcome(decision: str, result: str, score: int, category: str) -> None:
    with _connect() as connection:
        connection.execute(
            """INSERT INTO outcomes (decision, result, score, category)
               VALUES (?, ?, ?, ?)""",
            (decision, result, score, category),
        )


def outcome_counts() -> list[dict[str, str | int]]:
    with _connect() as connection:
        rows = connection.execute("""
            SELECT category, COUNT(*) AS total
            FROM outcomes
            GROUP BY category
            ORDER BY category COLLATE NOCASE
        """).fetchall()

    # The old endpoint returned fixed demo totals. These counts come from records
    # actually submitted to this Python service.
    return [
        {"category": row["category"], "total_count": str(row["total"]), "reliability": 0}
        for row in rows
    ]
