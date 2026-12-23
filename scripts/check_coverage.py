"""Require independent line and branch floors using exact counts."""

import json
import sys
from pathlib import Path


def check(totals: dict[str, object]) -> None:
    for label, key, minimum in (
        ("lines", "statements", 80),
        ("branches", "branches", 75),
    ):
        hit = totals[f"covered_{label}"]
        total = totals[f"num_{key}"]
        if (
            type(hit) is not int
            or type(total) is not int
            or not 0 <= hit <= total
            or total == 0
        ):
            raise ValueError(f"Invalid {label} coverage counts")
        print(f"{label}: {hit}/{total} ({100 * hit / total:.2f}%)")
        if 100 * hit < minimum * total:
            raise SystemExit(f"{label} coverage below {minimum}%")


if __name__ == "__main__":
    check(json.loads(Path(sys.argv[1]).read_text())["totals"])
