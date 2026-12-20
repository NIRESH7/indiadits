import asyncio
import json
import logging
import websockets

from cache import WhaleStore
from client_hub import ClientHub
from config import BINANCE_WS_URL, WHALE_MIN_USD, WHALE_SYMBOLS

logger = logging.getLogger("coindits.stream")


class BinanceStream:
    def __init__(self, whale_store: WhaleStore) -> None:
        self._whale_store = whale_store
        self._hub: ClientHub | None = None
        self._ws = None
        self._task: asyncio.Task | None = None
        self._running = False
        self._req_id = 1
        self._top_symbols: list[str] = []
        self._live_tickers: dict[str, dict] = {}
        self._kline_streams: set[str] = set()

    def attach_hub(self, hub: ClientHub) -> None:
        self._hub = hub

    async def set_top_symbols(self, symbols: list[str]) -> None:
        next_symbols = [s.upper() for s in symbols]
        old_set = set(self._top_symbols)
        new_set = set(next_symbols)
        self._top_symbols = next_symbols
        if not self._ws:
            return
        removed = [f"{s.lower()}@ticker" for s in (old_set - new_set)]
        added = [f"{s.lower()}@ticker" for s in (new_set - old_set)]
        if removed:
            await self._send_control("UNSUBSCRIBE", removed)
        if added:
            await self._send_control("SUBSCRIBE", added)

    def get_live_ticker(self, symbol: str) -> dict | None:
        return self._live_tickers.get(symbol.upper())

    def start(self) -> None:
        if self._running:
            return
        self._running = True
        self._task = asyncio.create_task(self._run_loop())

    async def stop(self) -> None:
        self._running = False
        if self._ws:
            try:
                await self._ws.close()
            except Exception:
                pass
        if self._task:
            self._task.cancel()
            try:
                await self._task
            except asyncio.CancelledError:
                pass

    async def subscribe_kline(self, symbol: str, interval: str) -> None:
        stream = f"{symbol.lower()}@kline_{interval}"
        if stream in self._kline_streams:
            return
        self._kline_streams.add(stream)
        await self._send_control("SUBSCRIBE", [stream])

    async def unsubscribe_kline(self, symbol: str, interval: str) -> None:
        stream = f"{symbol.lower()}@kline_{interval}"
        if stream not in self._kline_streams:
            return
        self._kline_streams.discard(stream)
        await self._send_control("UNSUBSCRIBE", [stream])

    def _base_streams(self) -> list[str]:
        streams = [f"{s.lower()}@ticker" for s in self._top_symbols]
        streams.extend(f"{s.lower()}@aggTrade" for s in WHALE_SYMBOLS)
        streams.extend(self._kline_streams)
        return streams

    async def _send_control(self, method: str, params: list[str]) -> None:
        if not self._ws or not params:
            return
        try:
            self._req_id += 1
            await self._ws.send(json.dumps({
                "method": method,
                "params": params,
                "id": self._req_id,
            }))
        except Exception as err:
            logger.warning("Failed to send %s: %s", method, err)

    async def _run_loop(self) -> None:
        delay = 1.0
        while self._running:
            try:
                async with websockets.connect(
                    BINANCE_WS_URL,
                    ping_interval=20,
                    ping_timeout=20,
                    max_queue=512,
                ) as ws:
                    self._ws = ws
                    delay = 1.0
                    streams = self._base_streams()
                    if streams:
                        await self._send_control("SUBSCRIBE", streams)
                    logger.info("Connected to Binance stream (%d channels)", len(streams))

                    async for raw in ws:
                        await self._handle_message(raw)
            except asyncio.CancelledError:
                break
            except Exception as err:
                logger.warning("Binance stream dropped (%s), retrying in %.0fs", err, delay)
                self._ws = None
                await asyncio.sleep(delay)
                delay = min(delay * 2, 30.0)

    async def _handle_message(self, raw: str) -> None:
        if not self._hub:
            return
        msg = json.loads(raw)
        event = msg.get("e")

        if event == "24hrTicker":
            symbol = msg["s"]
            item = {
                "symbol": symbol,
                "baseAsset": symbol[:-4] if symbol.endswith("USDT") else symbol,
                "price": float(msg["c"]),
                "changePct": float(msg["P"]),
                "volume": float(msg["q"]),
                "high": float(msg["h"]),
                "low": float(msg["l"]),
            }
            self._live_tickers[symbol] = item
            await self._hub.broadcast_all({"type": "ticker", "data": item})

        elif event == "aggTrade":
            price = float(msg["p"])
            qty = float(msg["q"])
            usd_val = price * qty
            if usd_val <= WHALE_MIN_USD:
                return
            # Binance sets m=True when the buyer is the market maker (seller-initiated).
            trade = {
                "symbol": msg["s"],
                "side": "SELL" if msg["m"] else "BUY",
                "price": price,
                "qty": qty,
                "usdValue": round(usd_val, 2),
                "time": int(msg["T"]),
            }
            self._whale_store.add(trade)
            await self._hub.broadcast_all({"type": "whale", "data": trade})

        elif event == "kline":
            k = msg["k"]
            symbol = msg["s"]
            interval = k["i"]
            candle = {
                "symbol": symbol,
                "interval": interval,
                "time": int(k["t"]),
                "open": float(k["o"]),
                "high": float(k["h"]),
                "low": float(k["l"]),
                "close": float(k["c"]),
                "volume": float(k["v"]),
                "closed": bool(k["x"]),
            }
            await self._hub.broadcast_kline(symbol, interval, {"type": "kline", "data": candle})
