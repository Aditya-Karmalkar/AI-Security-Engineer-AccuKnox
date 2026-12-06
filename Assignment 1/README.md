# Assignment 1 — Python and Database Work

**Candidate:** Aditya Karmalkar

## 1. Fetch books, save them to SQLite, and display them

[`books_api_sqlite.py`](books_api_sqlite.py) fetches books from the Open Library Search API, stores the title, author names, and first publication year in SQLite, then displays the stored rows. It uses request timeouts, parameterized SQL, and a stable work key to avoid duplicate records.

From the repository root, install dependencies and run it:

```bash
python -m pip install -r "Assignment 1/requirements.txt"
python "Assignment 1/books_api_sqlite.py" --query "artificial intelligence" --limit 20
```

## 2. Fetch student scores, calculate averages, and make a bar chart

[`student_scores_chart.py`](student_scores_chart.py) fetches scores from an API, calculates each student's average and the overall average, then saves a chart as `student_scores.png`. The assignment did not provide a scores endpoint, so [`sample_scores_api.py`](sample_scores_api.py) serves a small sample API locally.

Run the sample API in one terminal:

```bash
python "Assignment 1/sample_scores_api.py"
```

In a second terminal, fetch the scores and make the chart:

```bash
python "Assignment 1/student_scores_chart.py"
```

The chart script also accepts another compatible endpoint through `--api-url` or the `STUDENT_SCORES_API_URL` environment variable.

## 3. Import a CSV into SQLite

[`csv_to_sqlite.py`](csv_to_sqlite.py) imports a CSV with `name` and `email` columns. It trims whitespace, normalizes email case, skips incomplete rows, and enforces unique email addresses.

```bash
python "Assignment 1/csv_to_sqlite.py" users.csv --database users.db
```

## 4. Most complex Python code

[`beforeyou_python_port/app.py`](beforeyou_python_port/app.py) is the FastAPI port of my BeforeYou backend. It provides the mining and chat routes, validates requests, and connects the app to SQLite, Mistral, and the search module. See the [port README](beforeyou_python_port/README.md) for setup and limitations.

## 5. Most complex database work

[`curamind/schema_reference.sql`](curamind/schema_reference.sql) is a SQL reference schema reconstructed from the CuraMind schema I used for my college final-year project. It covers users, doctors, prescriptions, appointments, health data, records, notifications, and chat. The [original schema notes](curamind/mobile_schema.md) are included too.

The SQL file is not an export of the deployed database. It assumes `users.id` maps to Supabase `auth.uid()` and uses owner-scoped RLS. Review that assumption and the policies against CuraMind's actual authentication setup before applying it. The source notes describe broader MVP access; this reference keeps health-record files private.
