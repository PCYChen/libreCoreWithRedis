#!/usr/bin/env bash
# Stop the app started with: ./start.sh --background
# MySQL and Redis are left running (they are system services).

set -euo pipefail

cd "$(dirname "$0")"

if [ ! -f app.pid ]; then
    echo "app.pid not found. Is the app running in background mode?"
    exit 1
fi

PID="$(cat app.pid)"
if kill -0 "$PID" 2>/dev/null; then
    echo "Stopping app (PID $PID)..."
    kill "$PID"
    rm -f app.pid
    echo "Stopped."
else
    echo "Process $PID is not running. Cleaning up app.pid."
    rm -f app.pid
fi
