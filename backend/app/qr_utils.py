from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class ParsedQrPayload:
    session: str | None
    token: str | None
    lecture: str | None


def parse_qr_payload(raw: str) -> ParsedQrPayload:
    # Expected mock-like format: key=value;key=value
    session = None
    token = None
    lecture = None

    parts = [p.strip() for p in raw.split(";") if p.strip()]
    for part in parts:
        if "=" not in part:
            continue
        key, value = part.split("=", 1)
        key = key.strip().lower()
        value = value.strip()
        if key == "session":
            session = value
        elif key == "token":
            token = value
        elif key == "lecture":
            lecture = value

    return ParsedQrPayload(session=session, token=token, lecture=lecture)
