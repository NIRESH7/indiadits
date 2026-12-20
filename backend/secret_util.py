import base64


def decode_secret(encoded: str, key: str) -> str:
    if not key:
        raise ValueError("XOR key cannot be empty")
    raw = base64.b64decode(encoded)
    key_bytes = key.encode("utf-8")
    out = bytes(b ^ key_bytes[i % len(key_bytes)] for i, b in enumerate(raw))
    return out.decode("utf-8", errors="replace")
