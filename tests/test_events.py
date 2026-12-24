"""Check each event example and incompatible mutations against the v1 schema."""

import json
from pathlib import Path

import pytest
from jsonschema import Draft202012Validator, FormatChecker, ValidationError, validate

ROOT = Path(__file__).resolve().parents[1] / "contracts/events"
SCHEMA = json.loads((ROOT / "domain-v1.schema.json").read_text())


def check_event(event: object) -> None:
    validate(event, SCHEMA, cls=Draft202012Validator, format_checker=FormatChecker())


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
    check_event(event)
    assert path.stem == event["event_type"]
    assert event["aggregate_id"] == event["payload"][event["aggregate_type"] + "_id"]
    assert event["correlation_id"] == event["payload"]["booking_id"]
    check_event({**event, "extension": True})
    for field in SCHEMA["required"]:
        with pytest.raises(ValidationError):
            check_event({k: v for k, v in event.items() if k != field})
    for field in event["payload"]:
        payload = event["payload"].copy()
        del payload[field]
        with pytest.raises(ValidationError):
            check_event({**event, "payload": payload})
    for change in (
        {"occurred_at": "yesterday"},
        {"event_id": "invalid"},
        {"event_version": 2},
        {"producer": "unknown"},
        {"event_type": "booking.unknown"},
    ):
        with pytest.raises(ValidationError):
            check_event({**event, **change})


def test_legacy_creation_is_valid_but_partial_payment_instructions_are_not() -> None:
    event = json.loads((ROOT / "examples/booking.created.json").read_text())
    for field in ("payment_id", "currency", "amount_minor", "expires_at"):
        del event["payload"][field]
        if field != "expires_at":
            with pytest.raises(ValidationError):
                check_event(event)
    check_event(event)


def test_cancellation_after_confirmation_requires_payment_reference() -> None:
    event = json.loads((ROOT / "examples/booking.cancelled.json").read_text())
    event["payload"]["revision"] = 3
    with pytest.raises(ValidationError):
        check_event(event)
    event["payload"]["payment_id"] = event["event_id"]
    check_event(event)


def test_currency_v1() -> None:
    fixture = json.loads((ROOT / "currency-v1.json").read_text())
    assert SCHEMA["$defs"]["currency"]["enum"] == fixture["supported"]
    assert {"USD", "JPY", "KWD"} <= set(fixture["supported"])
    for path in EXAMPLES:
        event = json.loads(path.read_text())
        payload = event["payload"]
        if "currency" in payload:
            for code in ("USD", "JPY", "KWD"):
                payload["currency"] = code
                check_event(event)
            for code in fixture["rejected"]:
                payload["currency"] = code
                with pytest.raises(ValidationError):
                    check_event(event)
