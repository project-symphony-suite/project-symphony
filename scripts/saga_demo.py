"""Run the packaged saga against an isolated, disposable Compose project."""

import json
import os
import socket
import subprocess
import time
import urllib.error
import urllib.request
from collections.abc import Callable, Generator
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
from pathlib import Path
from uuid import UUID, uuid4

import jwt
from cryptography.hazmat.primitives.asymmetric import ec
from jwt.algorithms import ECAlgorithm

ROOT = Path(__file__).resolve().parents[1]
PROJECT = "saga" + uuid4().hex[:12]
JAVA = os.getenv("JAVA", "java")
DBMATE = os.getenv("DBMATE", "dbmate")
SERVICES = ("booking", "payment")
GUEST = uuid4()
SIGNER = ec.generate_private_key(ec.SECP256R1())


def public_keys() -> str:
    public = json.loads(ECAlgorithm.to_jwk(SIGNER.public_key()))
    return json.dumps(
        {"keys": [{**public, "kid": PROJECT, "alg": "ES256", "use": "sig"}]}
    )


def guest_token() -> str:
    issued = int(time.time())
    return jwt.encode(
        {
            "iss": "identity-service",
            "aud": "symphony-api",
            "sub": str(GUEST),
            "role": "guest",
            "iat": issued,
            "exp": issued + 300,
        },
        jwt.Key.load(SIGNER, "ES256"),
        algorithm="ES256",
        headers={"kid": PROJECT},
    )


def port() -> str:
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        return str(sock.getsockname()[1])


PG = port()
KAFKA = port()
COMPOSE = [
    "docker",
    "compose",
    "--env-file",
    ".env.example",
    "-p",
    PROJECT,
    "--profile",
    "core",
]


def compose(*args: str) -> str:
    return subprocess.check_output(
        [*COMPOSE, *args],
        cwd=ROOT,
        text=True,
        timeout=150,
        env={**os.environ, "POSTGRES_PORT": PG, "KAFKA_PORT": KAFKA},
    ).strip()


def sql(service: str, query: str) -> str:
    return compose(
        "exec",
        "-T",
        "postgres",
        "psql",
        "-XAtq",
        "-v",
        "ON_ERROR_STOP=1",
        "-U",
        service,
        "-d",
        service,
        "-c",
        query,
    )


def url(service: str) -> str:
    return f"postgres://{service}:{service}_local_only@127.0.0.1:{PG}/{service}?sslmode=disable"


def wait_for(label: str, condition: Callable[[], bool], seconds: int = 45) -> None:
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        try:
            if condition():
                return
        except urllib.error.URLError:
            pass
        time.sleep(0.35)
    raise TimeoutError(label)


@contextmanager
def service(name: str, **settings: str) -> Generator[str, None, None]:
    http = port()
    env = {
        k: v
        for k, v in os.environ.items()
        if not k.startswith(
            ("KAFKA_", "SAGA_", "SIMULATOR_", "REDIS_", "JWT_", "PAYMENT_INTENT_TOKEN")
        )
    }
    env.update(
        {
            f"{name.upper()}_DATABASE_URL": url(name),
            "HTTP_ADDR": ":" + http,
            "HTTP_PORT": http,
            "JWT_JWKS": public_keys(),
            "KAFKA_BOOTSTRAP_SERVERS": "localhost:" + KAFKA,
            **settings,
        }
    )
    jar = (
        ROOT.parent
        / f"{name}-service"
        / "target"
        / f"{name}-service-0.1.0-SNAPSHOT.jar"
    )
    process = subprocess.Popen(
        [JAVA, "-jar", str(jar)], env=env, stdout=subprocess.DEVNULL
    )
    host = "http://127.0.0.1:" + http
    try:

        def ready() -> bool:
            if process.poll() is not None:
                raise RuntimeError(f"{name} exited")
            with urllib.request.urlopen(host + "/ready", timeout=2) as response:
                return int(response.status) == 200

        wait_for(name + " readiness", ready)
        yield host
    finally:
        process.terminate()
        try:
            process.wait(timeout=20)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()


def post(endpoint: str, data: dict[str, str], key: str) -> tuple[int, bytes]:
    request = urllib.request.Request(
        endpoint,
        json.dumps(data).encode(),
        headers={
            "Authorization": "Bearer " + guest_token(),
            "Idempotency-Key": key,
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(request, timeout=12) as response:
            return int(response.status), bytes(response.read())
    except urllib.error.HTTPError as error:
        with error:
            return error.code, error.read()


def booking_id(body: bytes) -> UUID:
    document: object = json.loads(body)
    match document:
        case {"id": str(identifier)}:
            return UUID(identifier)
        case _:
            raise ValueError("Expected a booking object with a UUID id")


def reserve(host: str, contention: bool = False) -> tuple[UUID, UUID]:
    prop, unit, key = (uuid4() for _ in range(3))
    user = GUEST
    sql(
        "booking",
        f"""
    INSERT INTO properties(id,owner_user_id,name) VALUES ('{prop}','{user}','Saga drill');
    INSERT INTO property_units(id,property_id,unit_code,capacity) VALUES ('{unit}','{prop}','demo',1);
    INSERT INTO availability_slots(property_unit_id,available_on,remaining_units,price_minor,currency)
    VALUES ('{unit}','2031-01-01',1,1250,'USD'),('{unit}','2031-01-02',1,1500,'USD');
    """,
    )
    data = {
        "listingId": str(unit),
        "userId": str(user),
        "checkIn": "2031-01-01",
        "checkOut": "2031-01-03",
    }
    endpoint = host + "/v1/bookings"

    def submit(_: int) -> tuple[int, bytes]:
        return post(endpoint, data, str(key))

    with ThreadPoolExecutor(4) as pool:
        replies = list(pool.map(submit, range(4)))
    assert len(set(replies)) == 1 and replies[0][0] == 201, replies
    booking = booking_id(replies[0][1])
    assert post(endpoint, {**data, "checkOut": "2031-01-02"}, str(key))[0] == 409
    if contention:
        assert post(endpoint, data, str(uuid4()))[0] == 409
    return booking, unit


def verify(pair: tuple[UUID, UUID], state: str, payment: str, remaining: int) -> None:
    booking, unit = pair
    wait_for(
        state,
        lambda: (
            sql("booking", f"SELECT status FROM bookings WHERE id='{booking}'") == state
        ),
    )
    wait_for(
        payment,
        lambda: (
            sql(
                "payment",
                f"SELECT status FROM payment_intents WHERE booking_id='{booking}'",
            )
            == payment
        ),
    )
    assert (
        sql(
            "booking",
            f"SELECT count(*) FROM availability_slots WHERE property_unit_id='{unit}' AND remaining_units={remaining}",
        )
        == "2"
    )
    assert (
        sql(
            "payment",
            f"SELECT count(*) FROM payment_transactions t JOIN payment_intents p ON p.id=t.payment_intent_id WHERE booking_id='{booking}' AND operation='AUTHORIZE' AND p.amount_minor=2750",
        )
        == "1"
    )
    if payment == "CANCELLED":
        assert (
            sql(
                "payment",
                f"SELECT count(*),sum(l.amount_minor) FROM ledger_entries l JOIN payment_intents p ON p.id=l.payment_intent_id WHERE booking_id='{booking}'",
            )
            == "2|0"
        )
    print(f"{state} / {payment}, each night remaining={remaining}", flush=True)


def exercise() -> None:
    with service("booking", BOOKING_HOLD_SECONDS="60") as host:
        pair = reserve(host, True)
        assert (
            sql("booking", f"SELECT status FROM bookings WHERE id='{pair[0]}'")
            == "PENDING_PAYMENT"
        )
        print(
            "Payment offline: one pending booking, concurrent replays identical, changed request and competing hold rejected",
            flush=True,
        )
        with service("payment"):
            verify(pair, "CONFIRMED", "AUTHORIZED", 0)
            for _ in range(2):
                assert (
                    post(host + f"/v1/bookings/{pair[0]}/cancel", {}, str(uuid4()))[0]
                    == 200
                )
            verify(pair, "CANCELLED", "CANCELLED", 1)
        with service("payment", SIMULATOR_APPROVE="false"):
            verify(reserve(host), "CANCELLED", "FAILED", 1)
    with (
        service("payment", SIMULATOR_LATENCY_MS="12000"),
        service("booking", BOOKING_HOLD_SECONDS="7") as host,
    ):
        pair = reserve(host)
        wait_for(
            "expiry before authorization",
            lambda: (
                sql("booking", f"SELECT status FROM bookings WHERE id='{pair[0]}'")
                == "EXPIRED"
            ),
        )
        assert (
            sql(
                "payment",
                f"SELECT count(*) FROM payment_intents WHERE booking_id='{pair[0]}'",
            )
            == "0"
        )
        verify(pair, "EXPIRED", "CANCELLED", 1)


def main() -> None:
    if not __debug__:
        raise RuntimeError("Assertions are required")
    try:
        compose("up", "-d", "--wait", "--wait-timeout", "110", "postgres", "kafka")
        for name in SERVICES:
            subprocess.run(
                [
                    DBMATE,
                    "--migrations-dir",
                    "db/migrations",
                    "--no-dump-schema",
                    "migrate",
                ],
                cwd=ROOT.parent / (name + "-service"),
                env={**os.environ, "DATABASE_URL": url(name)},
                check=True,
                timeout=30,
            )
            for suffix in ("", ".saga.dlq"):
                compose(
                    "exec",
                    "-T",
                    "kafka",
                    "/opt/kafka/bin/kafka-topics.sh",
                    "--bootstrap-server",
                    "localhost:29092",
                    "--create",
                    "--topic",
                    f"ps.{name}.v1{suffix}",
                    "--partitions",
                    "3",
                    "--replication-factor",
                    "1",
                )
        exercise()
    finally:
        compose("down", "--volumes")


if __name__ == "__main__":
    main()
