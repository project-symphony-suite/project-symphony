import pytest

from scripts.check_coverage import check


def test_exact_thresholds() -> None:
    totals: dict[str, object] = {
        "covered_lines": 80,
        "num_statements": 100,
        "covered_branches": 75,
        "num_branches": 100,
    }
    check(totals)
    for field in ("covered_lines", "covered_branches"):
        with pytest.raises(SystemExit):
            check({**totals, field: 74})
        for invalid in (None, True, 101, -1):
            with pytest.raises(ValueError):
                check({**totals, field: invalid})
    with pytest.raises(ValueError):
        check({**totals, "num_branches": 0, "covered_branches": 0})
