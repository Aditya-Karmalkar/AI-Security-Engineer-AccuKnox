"""Fetch student scores from an API, calculate averages, and save a bar chart."""

import argparse
import os
from pathlib import Path

import matplotlib.pyplot as plt
import requests

DEFAULT_API_URL = "http://127.0.0.1:8000/api/students/scores"


def load_students(api_url: str) -> list[dict]:
    response = requests.get(api_url, timeout=20)
    response.raise_for_status()
    payload = response.json()
    students = payload.get("students", []) if isinstance(payload, dict) else payload
    if not isinstance(students, list):
        raise ValueError("Expected a JSON array or an object with a students array.")
    return students


def extract_scores(student: dict) -> list[float]:
    raw_scores = student.get("scores")
    if raw_scores is None and "score" in student:
        raw_scores = [student["score"]]
    if not isinstance(raw_scores, list):
        return []
    scores = []
    for value in raw_scores:
        try:
            scores.append(float(value))
        except (TypeError, ValueError):
            continue
    return scores


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--api-url",
        default=os.environ.get("STUDENT_SCORES_API_URL", DEFAULT_API_URL),
        help="Scores API endpoint (defaults to the included local sample API)",
    )
    args = parser.parse_args()

    students = load_students(args.api_url)
    names: list[str] = []
    averages: list[float] = []
    all_scores: list[float] = []

    for index, student in enumerate(students, start=1):
        scores = extract_scores(student)
        if not scores:
            continue
        names.append(str(student.get("name") or f"Student {index}"))
        averages.append(sum(scores) / len(scores))
        all_scores.extend(scores)

    if not averages:
        raise SystemExit("The API returned no usable student scores.")

    overall_average = sum(all_scores) / len(all_scores)
    print(f"Overall average across {len(all_scores)} scores: {overall_average:.2f}")
    for name, average in zip(names, averages):
        print(f"{name}: {average:.2f}")

    plt.figure(figsize=(max(8, len(names) * 0.7), 5))
    plt.bar(names, averages, color="#356AE6")
    plt.axhline(
        overall_average,
        color="#D94841",
        linestyle="--",
        label=f"Overall average: {overall_average:.2f}",
    )
    plt.xlabel("Student")
    plt.ylabel("Average test score")
    plt.title("Average Test Scores by Student")
    plt.xticks(rotation=30, ha="right")
    plt.legend()
    plt.tight_layout()
    output = Path("student_scores.png")
    plt.savefig(output, dpi=160)
    print(f"Chart saved to {output.resolve()}")


if __name__ == "__main__":
    main()
