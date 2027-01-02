"""Failure and lifecycle checks for the disposable saga drill."""

import io
import subprocess
import time
import urllib.error
import urllib.request
from email.message import Message
from unittest.mock import MagicMock, patch
from uuid import uuid4

import jwt
import pytest

from scripts import saga_demo as demo


@pytest.mark.parametrize(
    "body",
    [
        b"null",
        b"{}",
        b"[]",
        b'{"id":null}',
        b'{"id":17}',
        b'{"id":"bad"}',
        b"{",
        b"\xff",
    ],
)
def test_reject_invalid_booking_response(body: bytes) -> None:
    with pytest.raises(ValueError):
        demo.booking_id(body)


def test_poll_retry_and_deadline() -> None:
    with patch.object(time, "sleep") as sleep:
        demo.wait_for(
            "worker",
            MagicMock(side_effect=[urllib.error.URLError("offline"), False, True]),
        )
        assert sleep.call_count == 2
        with pytest.raises(TimeoutError, match="worker"):
            demo.wait_for("worker", lambda: False, 0)


def test_http_error_releases_stream() -> None:
    body = io.BytesIO(b"conflict")
    error = urllib.error.HTTPError("http://localhost", 409, "conflict", Message(), body)
    with patch.object(urllib.request, "urlopen", side_effect=error):
        assert demo.post("http://localhost", {}, "key") == (409, b"conflict")
    assert body.closed


def test_child_exit_and_forced_cleanup() -> None:
    with patch.object(subprocess, "Popen") as spawn:
        child = spawn.return_value
        child.poll.return_value = 1
        child.wait.side_effect = [subprocess.TimeoutExpired("java", 20), 1]
        with (
            pytest.raises(RuntimeError, match="booking exited"),
            demo.service("booking"),
        ):
            pytest.fail("exited worker was reported ready")
        child.terminate.assert_called_once()
        child.kill.assert_called_once()
        assert child.wait.call_count == 2


def test_saga_drill_contract() -> None:
    identifier = uuid4()
    success = (201, ('{"id":"' + str(identifier) + '"}').encode())
    rejected = (409, b"conflict")
    replies = (
        [success] * 4
        + [rejected, rejected, (200, b""), (200, b"")]
        + ([success] * 4 + [rejected]) * 2
    )
    db = [
        "",
        "PENDING_PAYMENT",
        "CONFIRMED",
        "AUTHORIZED",
        "2",
        "1",
        "CANCELLED",
        "CANCELLED",
        "2",
        "1",
        "2|0",
        "",
        "CANCELLED",
        "FAILED",
        "2",
        "1",
        "",
        "EXPIRED",
        "0",
        "EXPIRED",
        "CANCELLED",
        "2",
        "1",
        "2|0",
    ]
    with (
        patch.object(subprocess, "Popen") as spawn,
        patch.object(urllib.request, "urlopen") as http,
        patch.object(demo, "post", side_effect=replies) as post,
        patch.object(subprocess, "check_output", side_effect=db) as query,
    ):
        spawn.return_value.poll.return_value = None
        http.return_value.__enter__.return_value.status = 200
        demo.exercise()
        assert post.call_count == len(replies)
        assert query.call_count == len(db)
        assert spawn.return_value.terminate.call_count == 5


def test_post_and_cleanup_after_migration_failure() -> None:
    with patch.object(urllib.request, "urlopen") as http:
        response = http.return_value.__enter__.return_value
        response.status = 201
        response.read.return_value = b"ok"
        assert demo.post("http://localhost", {}, "key") == (201, b"ok")
    with (
        patch.object(demo, "compose") as compose,
        patch.object(
            subprocess,
            "run",
            side_effect=subprocess.CalledProcessError(1, "dbmate"),
        ),
    ):
        with pytest.raises(subprocess.CalledProcessError):
            demo.main()
        compose.assert_called_with("down", "--volumes")


def test_disposable_project_lifetime() -> None:
    with (
        patch.object(demo, "compose") as compose,
        patch.object(subprocess, "run") as migrate,
        patch.object(demo, "exercise") as exercise,
    ):
        demo.main()
        assert migrate.call_count == 2
        assert compose.call_count == 6
        exercise.assert_called_once()
        compose.assert_called_with("down", "--volumes")


def test_synthetic_guest_uses_only_disposable_public_keys() -> None:
    public = jwt.PyJWKSet.from_json(demo.public_keys())[demo.PROJECT]
    token = demo.guest_token()
    claims = jwt.decode(
        token,
        public,
        algorithms=["ES256"],
        issuer="identity-service",
        audience="symphony-api",
    )
    assert claims["sub"] == str(demo.GUEST)
    assert claims["role"] == "guest"
    assert claims["exp"] - claims["iat"] == 300
    assert '"d":' not in demo.public_keys()
