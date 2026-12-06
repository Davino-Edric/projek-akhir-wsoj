#!/usr/bin/env bash
set -euo pipefail
DATE_TAG="$(date +%Y-%m-%d)"
TS_TAG="$(date +%Y%m%d_%H%M%S)"
RAW_DIR="data/raw/${DATE_TAG}"
APACHE_LOG="/var/log/apache2/access.log"
JSON_URL="${BMKG_JSON_URL:-https://data.bmkg.go.id/DataMKG/TEWS/gempaterkini.json}"
mkdir -p "$RAW_DIR"

if ! ping -c 1 -W 2 8.8.8.8 >/dev/null 2>&1; then
  echo "[WARN] Ping ke 8.8.8.8 gagal pada ${TS_TAG}" >&2
fi

if ! nc -z -w 3 data.bmkg.go.id 443 >/dev/null 2>&1 && ! curl -fsSI --max-time 5 "$JSON_URL" >/dev/null 2>&1; then
  echo "[ERROR] Tidak dapat menjangkau sumber data BMKG pada ${TS_TAG}" >&2
  exit 1
fi

curl -fsSL --max-time 15 "$JSON_URL" -o "${RAW_DIR}/bmkg_${TS_TAG}.json"

if [ -r "$APACHE_LOG" ]; then
  tail -n 200 "$APACHE_LOG" > "${RAW_DIR}/access_${TS_TAG}.log"
fi

echo "[OK] Ingestion selesai: ${RAW_DIR}/bmkg_${TS_TAG}.json"
