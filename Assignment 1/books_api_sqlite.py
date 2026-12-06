"""Fetch books from Open Library, store them in SQLite, and display them."""

import argparse
import sqlite3
from pathlib import Path

import requests

API_URL = "https://openlibrary.org/search.json"
DEFAULT_DATABASE = Path(__file__).with_name("books.db")


def fetch_books(query: str, limit: int) -> list[dict]:
    response = requests.get(
        API_URL,
        params={"q": query, "limit": limit},
        timeout=20,
    )
    response.raise_for_status()
    payload = response.json()
    return payload.get("docs", [])


def save_books(books: list[dict], database: Path) -> int:
    saved = 0
    with sqlite3.connect(database) as connection:
        connection.execute("""
            CREATE TABLE IF NOT EXISTS books (
                work_key TEXT PRIMARY KEY,
                title TEXT NOT NULL,
                author TEXT,
                publication_year INTEGER
            )
        """)

        for book in books:
            work_key = book.get("key")
            title = (book.get("title") or "").strip()
            if not work_key or not title:
                continue

            author = ", ".join(book.get("author_name", [])) or None
            year = book.get("first_publish_year")
            connection.execute("""
                INSERT INTO books (work_key, title, author, publication_year)
                VALUES (?, ?, ?, ?)
                ON CONFLICT(work_key) DO UPDATE SET
                    title = excluded.title,
                    author = excluded.author,
                    publication_year = excluded.publication_year
            """, (work_key, title, author, year))
            saved += 1
    return saved


def display_books(database: Path) -> None:
    with sqlite3.connect(database) as connection:
        rows = connection.execute("""
            SELECT title, author, publication_year
            FROM books
            ORDER BY title COLLATE NOCASE
        """).fetchall()

    if not rows:
        print("No books found in the database.")
        return

    for title, author, year in rows:
        print(f"{title} | {author or 'Unknown author'} | {year or 'Unknown year'}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--query", default="python", help="Open Library search query")
    parser.add_argument("--limit", type=int, default=20, help="Maximum number of results")
    parser.add_argument("--database", type=Path, default=DEFAULT_DATABASE)
    args = parser.parse_args()
    if args.limit < 1:
        parser.error("--limit must be at least 1")

    books = fetch_books(args.query, args.limit)
    saved = save_books(books, args.database)
    print(f"Stored or updated {saved} book records in {args.database}.")
    display_books(args.database)


if __name__ == "__main__":
    main()
