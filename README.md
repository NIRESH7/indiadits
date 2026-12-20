# Coindits

A real-time crypto market tracker built with **Flutter** (`/app`) and **FastAPI** (`/backend`), powered by Binance's public Spot API. The Flutter app only talks to the FastAPI backend, never directly to Binance.

## Architecture

- **Backend (`/backend`)**: Fetches and caches Binance REST endpoints in memory (TTL cache), maintains **one single WebSocket connection** to Binance (`data-stream.binance.vision`), filters `BTCUSDT`, `ETHUSDT`, and `SOLUSDT` trades above `$100,000` for the whale feed, and fans out live ticker, kline, and whale events to connected Flutter clients over `/ws`.
- **Flutter App (`/app`)**: Connects to the FastAPI backend via REST + a single auto-reconnecting WebSocket (`MarketSocket`). Displays Live Market, Candlestick Chart (`1m`, `15m`, `1h`, `1d`), Market Heatmap, and Whale Trades, with loading, error, and empty states on every screen.

## Setup Steps

### 1. Run the Backend (FastAPI)

```bash
cd backend
python -m venv .venv
```

Activate the virtual environment and install dependencies:

- **Windows (PowerShell):**
  ```powershell
  .\.venv\Scripts\Activate.ps1
  pip install -r requirements.txt
  ```
- **macOS / Linux:**
  ```bash
  source .venv/bin/activate
  pip install -r requirements.txt
  ```

Copy `.env.example` to `.env` (optional: add `SECRET_XOR_KEY` once provided for `GET /secret`), then start the server:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Verify it is running at `http://127.0.0.1:8000/health`.

### 2. Run the Flutter App

```bash
cd app
flutter pub get
flutter run
```

By default, the app connects to `http://127.0.0.1:8000`.

- **Physical Android phone via USB:** run `adb reverse tcp:8000 tcp:8000` before `flutter run`.
- **Android Emulator:** pass `--dart-define=API_BASE_URL=http://10.0.2.2:8000`.
- **Physical device over Wi-Fi:** pass `--dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:8000`.

## Packages Used & Why

### Backend (`/backend`)
- **`fastapi`**: Clean async REST and WebSocket routing with automatic validation.
- **`uvicorn`**: Fast ASGI server with WebSocket support.
- **`httpx`**: Async HTTP client for non-blocking Binance REST requests.
- **`websockets`**: Maintains the single persistent WebSocket to Binance with ping/pong keepalive and reconnect handling.
- **`python-dotenv`**: Loads Binance URLs and `SECRET_XOR_KEY` from `.env`.

### Mobile App (`/app`)
- **`flutter_riverpod`**: Predictable reactive state management for live WebSocket streams and async loading/error states.
- **`http`**: Lightweight REST client for `/api/markets`, `/api/klines`, `/api/whales`, and `/secret`.
- **`web_socket_channel`**: Cross-platform WebSocket client wrapped with exponential-backoff reconnection.
- **`intl`**: Consistent formatting for USD values, compact volumes, and trade timestamps.
- **`google_fonts`**: Clean `Plus Jakarta Sans` typography across all screens.
- **Custom `CustomPainter` & Treemap**: Built the candlestick chart and market heatmap directly in Flutter for full control over live candle updates, smooth panning/zooming, and zero third-party chart compatibility issues.

## What I Would Improve With More Time

- **Redis & TimescaleDB**: Replace the in-memory TTL cache and whale `deque` with Redis (for multi-instance scaling) and TimescaleDB/PostgreSQL (for persistent whale trade history and search).
- **Automated Tests**: Add FastAPI integration tests with mocked Binance frames and Flutter widget/golden tests for the candlestick chart and heatmap.
- **Chart Indicators & Gestures**: Add pinch-to-zoom, volume bars beneath candles, and moving-average overlays (`MA7` / `MA25`).
- **Search & Watchlist**: Add client-side filtering/sorting on the Live Market screen and local persistence for favorite pairs.
