from collections import deque
import time
from typing import Any


class TtlCache:
    def __init__(self, max_items: int = 200) -> None:
        self._max_items = max_items
        self._items: dict[str, tuple[float, Any]] = {}

    def get(self, key: str) -> Any | None:
        entry = self._items.get(key)
        if not entry:
            return None
        expires_at, value = entry
        if time.monotonic() > expires_at:
            self._items.pop(key, None)
            return None
        return value

    def set(self, key: str, value: Any, ttl: float) -> None:
        now = time.monotonic()
        if len(self._items) >= self._max_items and key not in self._items:
            expired = [k for k, (exp, _) in self._items.items() if now > exp]
            for k in expired:
                self._items.pop(k, None)
            if len(self._items) >= self._max_items:
                oldest = next(iter(self._items))
                self._items.pop(oldest, None)
        self._items[key] = (now + ttl, value)


class WhaleStore:
    def __init__(self, max_items: int = 100) -> None:
        self._trades: deque[dict[str, Any]] = deque(maxlen=max_items)

    def add(self, trade: dict[str, Any]) -> None:
        self._trades.appendleft(trade)

    def recent(self, limit: int = 50) -> list[dict[str, Any]]:
        return list(self._trades)[:limit]
