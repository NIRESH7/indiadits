import time
import httpx
from config import BINANCE_REST_URL, TOP_PAIR_LIMIT


class BinanceApi:
    def __init__(self) -> None:
        self._client = httpx.AsyncClient(base_url=BINANCE_REST_URL, timeout=12.0)

    async def close(self) -> None:
        await self._client.aclose()

    async def fetch_top_markets(self, limit: int = TOP_PAIR_LIMIT) -> list[dict]:
        resp = await self._client.get("/api/v3/ticker/24hr")
        resp.raise_for_status()
        rows = resp.json()

        usdt_pairs = []
        for row in rows:
            symbol = row.get("symbol", "")
            if not symbol.endswith("USDT"):
                continue
            price = float(row.get("lastPrice", 0) or 0)
            vol = float(row.get("quoteVolume", 0) or 0)
            if price <= 0 or vol <= 0:
                continue
            usdt_pairs.append({
                "symbol": symbol,
                "baseAsset": symbol[:-4],
                "price": price,
                "changePct": float(row.get("priceChangePercent", 0) or 0),
                "volume": vol,
                "high": float(row.get("highPrice", 0) or 0),
                "low": float(row.get("lowPrice", 0) or 0),
            })

        usdt_pairs.sort(key=lambda x: x["volume"], reverse=True)
        return usdt_pairs[:limit]

    async def fetch_klines(self, symbol: str, interval: str, limit: int = 100) -> list[dict]:
        resp = await self._client.get(
            "/api/v3/klines",
            params={"symbol": symbol.upper(), "interval": interval, "limit": limit},
        )
        resp.raise_for_status()
        raw = resp.json()

        now_ms = int(time.time() * 1000)
        return [
            {
                "time": int(k[0]),
                "open": float(k[1]),
                "high": float(k[2]),
                "low": float(k[3]),
                "close": float(k[4]),
                "volume": float(k[5]),
                "closed": int(k[6]) < now_ms,
            }
            for k in raw
        ]
