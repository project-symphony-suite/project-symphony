"""Check each event example and incompatible mutations against the v1 schema."""

import json
from pathlib import Path

import pytest
from jsonschema import Draft202012Validator, FormatChecker, ValidationError

ROOT = Path(__file__).resolve().parents[1] / "contracts/events"
SCHEMA = json.loads((ROOT / "domain-v1.schema.json").read_text())
VALIDATOR = Draft202012Validator(SCHEMA, format_checker=FormatChecker())
EXAMPLES = sorted((ROOT / "examples").glob("*.json"))


def test_catalog() -> None:
    Draft202012Validator.check_schema(SCHEMA)
    assert {path.stem for path in EXAMPLES} == {
        branch["properties"]["event_type"]["const"] for branch in SCHEMA["oneOf"]
    }
    assert len({json.loads(p.read_text())["event_id"] for p in EXAMPLES}) == len(
        EXAMPLES
    )


@pytest.mark.parametrize("path", EXAMPLES)
def test_event(path: Path) -> None:
    event = json.loads(path.read_text())
    VALIDATOR.validate(event)
    assert path.stem == event["event_type"]
    assert event["aggregate_id"] == event["payload"][event["aggregate_type"] + "_id"]
    assert event["correlation_id"] == event["payload"]["booking_id"]
    VALIDATOR.validate({**event, "extension": True})
    for field in SCHEMA["required"]:
        with pytest.raises(ValidationError):
            VALIDATOR.validate({k: v for k, v in event.items() if k != field})
    for field in event["payload"]:
        payload = event["payload"].copy()
        del payload[field]
        with pytest.raises(ValidationError):
            VALIDATOR.validate({**event, "payload": payload})
    for change in (
        {"occurred_at": "yesterday"},
        {"event_id": "invalid"},
        {"event_version": 2},
        {"producer": "unknown"},
        {"event_type": "booking.confirmed"},
    ):
        with pytest.raises(ValidationError):
            VALIDATOR.validate({**event, **change})
