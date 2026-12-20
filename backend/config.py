import os
from dotenv import load_dotenv

load_dotenv()

BINANCE_REST_URL = os.getenv("BINANCE_REST_URL", "https://data-api.binance.vision")
BINANCE_WS_URL = os.getenv("BINANCE_WS_URL", "wss://data-stream.binance.vision/ws")
SECRET_XOR_KEY = os.getenv("SECRET_XOR_KEY", "")

TOP_PAIR_LIMIT = 30
WHALE_MIN_USD = 100_000.0
WHALE_SYMBOLS = ("BTCUSDT", "ETHUSDT", "SOLUSDT")
VALID_INTERVALS = ("1m", "15m", "1h", "1d")

MARKET_CACHE_TTL = 15.0
KLINE_CACHE_TTL = {
    "1m": 10.0,
    "15m": 25.0,
    "1h": 45.0,
    "1d": 60.0,
}

ENCODED_SECRET = (
    "EAEbZRQXZB5yEBcRCnJrYwU8U3EiZBtYPDMlKlJxMCcqUjQtanhjOSZkLUQ0MWQoXjIoN3hD"
    "JixkO1g4LTd4Vj8nZCtSNDBkOlglK2RvGjUiPXhHIyonPRc8LDI9RHEsKnhYPyZkO18wMTB0"
    "FyIrKy9ZcSI3eEc0MSc9WSVjJzBWPyQheFEjLCl4QzkmZCtDMDEwdhcEMCF4QyYsZDtYPSw2"
    "KxcwLSB4RDksM3hDOSZkPl4/Iih4RzQxJz1ZJWMiN0VxJiU7X3EgKzFZcTYqPFIjYzAwUnEg"
    "LDlFJW0="
)
