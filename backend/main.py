from contextlib import asynccontextmanager
import logging
import re
from typing import Any
from fastapi import FastAPI, HTTPException, Query, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
import httpx

from binance_api import BinanceApi
from binance_stream import BinanceStream
from cache import TtlCache, WhaleStore
from client_hub import ClientHub
from config import (
    ENCODED_SECRET,
    KLINE_CACHE_TTL,
    MARKET_CACHE_TTL,
    SECRET_XOR_KEY,
    TOP_PAIR_LIMIT,
    VALID_INTERVALS,
)
from secret_util import decode_secret

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
logger = logging.getLogger("coindits.api")

SYMBOL_RE = re.compile(r"^[A-Za-z0-9]{4,20}$")

cache = TtlCache()
whale_store = WhaleStore(max_items=100)
binance_api = BinanceApi()
binance_stream = BinanceStream(whale_store)
hub = ClientHub(
    on_kline_needed=binance_stream.subscribe_kline,
    on_kline_unused=binance_stream.unsubscribe_kline,
)
binance_stream.attach_hub(hub)


async def load_top_markets() -> list[dict[str, Any]]:
    cached = cache.get("top_markets")
    if cached is not None:
        return [binance_stream.get_live_ticker(c["symbol"]) or c for c in cached]

    markets = await binance_api.fetch_top_markets(TOP_PAIR_LIMIT)
    cache.set("top_markets", markets, MARKET_CACHE_TTL)
    await binance_stream.set_top_symbols([m["symbol"] for m in markets])
    return [binance_stream.get_live_ticker(c["symbol"]) or c for c in markets]


@asynccontextmanager
async def lifespan(_: FastAPI):
    try:
        await load_top_markets()
    except Exception as err:
        logger.warning("Initial market fetch failed: %s", err)
    binance_stream.start()
    yield
    await binance_stream.stop()
    await binance_api.close()


app = FastAPI(title="Coindits Backend", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
async def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/api/markets")
async def get_markets() -> dict[str, Any]:
    try:
        items = await load_top_markets()
        return {"markets": items}
    except Exception as err:
        logger.warning("Failed to fetch markets: %s", err)
        raise HTTPException(status_code=502, detail="Unable to load market data")


@app.get("/api/klines")
async def get_klines(
    symbol: str = Query(..., pattern=r"^[A-Za-z0-9]{4,20}$"),
    interval: str = Query("1m"),
    limit: int = Query(100, ge=20, le=500),
) -> dict[str, Any]:
    if interval not in VALID_INTERVALS:
        raise HTTPException(status_code=400, detail=f"Invalid interval. Use one of {VALID_INTERVALS}")

    sym = symbol.upper()
    cache_key = f"klines:{sym}:{interval}:{limit}"
    cached = cache.get(cache_key)
    if cached is not None:
        return {"symbol": sym, "interval": interval, "candles": cached}

    try:
        candles = await binance_api.fetch_klines(sym, interval, limit)
        ttl = KLINE_CACHE_TTL.get(interval, 15.0)
        cache.set(cache_key, candles, ttl)
        return {"symbol": sym, "interval": interval, "candles": candles}
    except httpx.HTTPStatusError as err:
        if 400 <= err.response.status_code < 500:
            raise HTTPException(status_code=400, detail="Unknown trading symbol")
        logger.warning("Upstream kline error for %s: %s", sym, err)
        raise HTTPException(status_code=502, detail="Unable to load candle data")
    except Exception as err:
        logger.warning("Failed to fetch candles for %s: %s", sym, err)
        raise HTTPException(status_code=502, detail="Unable to load candle data")


@app.get("/api/whales")
async def get_whales(limit: int = Query(50, ge=1, le=100)) -> dict[str, Any]:
    return {"trades": whale_store.recent(limit)}


@app.get("/secret")
async def get_secret() -> dict[str, Any]:
    if not SECRET_XOR_KEY:
        return {
            "configured": False,
            "decoded": None,
            "message": "Set SECRET_XOR_KEY in backend/.env to decode the feature.",
        }
    return {
        "configured": True,
        "decoded": decode_secret(ENCODED_SECRET, SECRET_XOR_KEY),
    }


@app.websocket("/ws")
async def websocket_endpoint(ws: WebSocket) -> None:
    await hub.connect(ws)
    try:
        while True:
            msg = await ws.receive_json()
            if not isinstance(msg, dict):
                continue
            action = msg.get("action")
            if action == "subscribe_kline":
                symbol = msg.get("symbol", "")
                interval = msg.get("interval", "")
                if (
                    isinstance(symbol, str)
                    and SYMBOL_RE.match(symbol)
                    and interval in VALID_INTERVALS
                ):
                    await hub.subscribe_kline(ws, symbol, interval)
            elif action == "unsubscribe_kline":
                await hub.unsubscribe_kline(ws)
            elif action == "ping":
                await ws.send_json({"type": "pong"})
    except WebSocketDisconnect:
        await hub.disconnect(ws)
    except Exception as err:
        logger.debug("Client websocket closed with error: %s", err)
        await hub.disconnect(ws)
