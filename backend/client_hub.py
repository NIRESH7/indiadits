import asyncio
from collections.abc import Awaitable, Callable
from fastapi import WebSocket


KlineCallback = Callable[[str, str], Awaitable[None]]


class ClientHub:
    def __init__(
        self,
        on_kline_needed: KlineCallback,
        on_kline_unused: KlineCallback,
    ) -> None:
        self._clients: set[WebSocket] = set()
        self._client_klines: dict[WebSocket, tuple[str, str]] = {}
        self._kline_counts: dict[tuple[str, str], int] = {}
        self._on_kline_needed = on_kline_needed
        self._on_kline_unused = on_kline_unused

    async def connect(self, ws: WebSocket) -> None:
        await ws.accept()
        self._clients.add(ws)

    async def disconnect(self, ws: WebSocket) -> None:
        self._clients.discard(ws)
        await self.unsubscribe_kline(ws)

    async def subscribe_kline(self, ws: WebSocket, symbol: str, interval: str) -> None:
        key = (symbol.upper(), interval)
        prev = self._client_klines.get(ws)
        if prev == key:
            return
        if prev:
            await self.unsubscribe_kline(ws)

        self._client_klines[ws] = key
        count = self._kline_counts.get(key, 0) + 1
        self._kline_counts[key] = count
        if count == 1:
            await self._on_kline_needed(key[0], key[1])

    async def unsubscribe_kline(self, ws: WebSocket) -> None:
        prev = self._client_klines.pop(ws, None)
        if not prev:
            return
        remaining = self._kline_counts.get(prev, 1) - 1
        if remaining <= 0:
            self._kline_counts.pop(prev, None)
            await self._on_kline_unused(prev[0], prev[1])
        else:
            self._kline_counts[prev] = remaining

    async def broadcast_all(self, payload: dict) -> None:
        if not self._clients:
            return
        await self._send_many(list(self._clients), payload)

    async def broadcast_kline(self, symbol: str, interval: str, payload: dict) -> None:
        key = (symbol.upper(), interval)
        targets = [ws for ws, sub in self._client_klines.items() if sub == key]
        if targets:
            await self._send_many(targets, payload)

    async def _send_many(self, sockets: list[WebSocket], payload: dict) -> None:
        dead: list[WebSocket] = []

        async def _send(ws: WebSocket) -> None:
            try:
                await ws.send_json(payload)
            except Exception:
                dead.append(ws)

        await asyncio.gather(*(_send(ws) for ws in sockets))
        for ws in dead:
            await self.disconnect(ws)
