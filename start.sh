#!/usr/bin/env bash
# One-command startup for libreCoreWithRedis on Linux (no Docker).
#
# Usage:
#   ./start.sh              # start MySQL + Redis, init DB, build, run in foreground
#   ./start.sh --background # same, but run the app in the background (app.pid / app.log)
#
# Prerequisites: Java 21, MySQL 8, Redis, and a .env file (see .env.sample).

set -euo pipefail

cd "$(dirname "$0")"

BACKGROUND=0
if [ "${1:-}" = "--background" ]; then
    BACKGROUND=1
fi

# 1. Load environment variables (Spring Boot does not read .env by itself)
if [ ! -f .env ]; then
    echo "Error: .env not found. Run: cp .env.sample .env  and fill in DB_USERNAME / DB_PASSWORD" >&2
    exit 1
fi
set -a
# shellcheck disable=SC1091
source .env
set +a

: "${DB_USERNAME:?DB_USERNAME is not set in .env}"
: "${DB_PASSWORD:?DB_PASSWORD is not set in .env}"

# 2. Check required commands
for cmd in java mysql redis-cli; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: '$cmd' not found. Please install it first." >&2
        exit 1
    fi
done

# 3. Start MySQL and Redis if systemd is available (skip if already running)
start_service() {
    local name
    for name in "$@"; do
        if systemctl list-unit-files "${name}.service" >/dev/null 2>&1 \
           && systemctl cat "${name}.service" >/dev/null 2>&1; then
            echo "Starting ${name}..."
            sudo systemctl start "${name}"
            return 0
        fi
    done
    echo "Note: no systemd service found for: $* (assuming it is already running)"
}

if command -v systemctl >/dev/null 2>&1; then
    start_service mysql mysqld mariadb
    start_service redis-server redis
fi

# 4. Wait for MySQL and Redis to be ready
echo "Waiting for MySQL..."
for i in $(seq 1 30); do
    if mysqladmin ping -h 127.0.0.1 -u "$DB_USERNAME" -p"$DB_PASSWORD" --silent 2>/dev/null; then
        break
    fi
    if [ "$i" = "30" ]; then
        echo "Error: MySQL did not become ready in 30 seconds." >&2
        exit 1
    fi
    sleep 1
done

echo "Waiting for Redis..."
for i in $(seq 1 30); do
    if [ "$(redis-cli ping 2>/dev/null)" = "PONG" ]; then
        break
    fi
    if [ "$i" = "30" ]; then
        echo "Error: Redis did not become ready in 30 seconds." >&2
        exit 1
    fi
    sleep 1
done

# 5. Create database and table if they do not exist
echo "Initializing database myjdbc..."
mysql -h 127.0.0.1 -u "$DB_USERNAME" -p"$DB_PASSWORD" \
    -e "CREATE DATABASE IF NOT EXISTS myjdbc CHARACTER SET utf8mb4;"
mysql -h 127.0.0.1 -u "$DB_USERNAME" -p"$DB_PASSWORD" myjdbc < db/init.sql

# 6. Build and run the app
echo "Building..."
./mvnw -q -DskipTests package

JAR_FILE="$(ls target/*.jar | head -n 1)"
echo "Starting app: $JAR_FILE"
echo "API: http://localhost:8080/books/hot-searches?limit=10"

if [ "$BACKGROUND" = "1" ]; then
    nohup java -jar "$JAR_FILE" > app.log 2>&1 &
    echo $! > app.pid
    echo "App started in background, PID $(cat app.pid), log: app.log"
    echo "Stop it with: ./stop.sh"
else
    exec java -jar "$JAR_FILE"
fi
