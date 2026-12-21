"""Recompute the five published dashboard rates from the invented example."""
import csv
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def verify():
    exporter = (ROOT / "game/learning.gd").read_text(encoding="utf-8")
    columns = exporter.split("var columns := PackedStringArray([", 1)[1].split("])", 1)[0]
    schema = re.findall(r'"([a-z_]+)"', columns)
    with (ROOT / "docs/examples/synthetic-learning.csv").open(encoding="utf-8", newline="") as stream:
        reader = csv.DictReader(stream)
        if reader.fieldnames != schema or len(schema) != 23:
            raise ValueError("Example and exporter schemas differ")
        events = list(reader)
    if len(events) != 5 or any(e["legacy"] != "false" for e in events):
        raise ValueError("Expected five current-format synthetic events")
    attempts = [e for e in events if e["kind"] == "attempt"]
    first = [e for e in attempts if e["attempt"] == "1"]
    solo = [e for e in first if e["independent"] == "true"]

    def right(rows):
        return sum(e["correct"] == "true" for e in rows)

    def helped(rows):
        return sum(e["independent"] == "false" for e in rows)

    results = [
        ("First answers correct", right(first), len(first)),
        ("Independent first accuracy", right(solo), len(solo)),
        ("All answers correct", right(attempts), len(attempts)),
        ("Assisted or retried", helped(attempts), len(attempts)),
        ("Help before first answer", helped(first), len(first)),
    ]
    analysis = (ROOT / "docs/analytics.md").read_text(encoding="utf-8").splitlines()
    for label, numerator, denominator in results:
        rate = int(100 * numerator / denominator + 0.5)
        expected = f"{numerator}/{denominator} · {rate}%"
        if not any(line.startswith(f"| {label} |") and line.endswith(f"| {expected} |") for line in analysis):
            raise ValueError(f"Check the documented rate for {label}")
        print(label, f"{numerator}/{denominator} ({rate}%)")


if __name__ == "__main__":
    verify()
