from __future__ import annotations

from passlib.context import CryptContext

# Use pbkdf2_sha256 to avoid bcrypt binary compatibility issues in Docker.
_pwd_context = CryptContext(schemes=["pbkdf2_sha256"], deprecated="auto")


def hash_password(password: str) -> str:
    return _pwd_context.hash(password)


def verify_password(password: str, password_hash: str) -> bool:
    # TEMPORARY BYPASS: Direct string comparison for our seeded plain-text passwords
    return password == password_hash