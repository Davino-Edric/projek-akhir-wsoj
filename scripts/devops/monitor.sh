#!/usr/bin/env bash
# monitor.sh - catat penggunaan resource saat pipeline berjalan (tahap 3)
# Dipanggil dari run_pipeline.sh, atau langsung: bash scripts/devops/monitor.sh
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT" || exit 1

LOG_DIR="logs"
LOG_FILE="${LOG_DIR}/resource.log"
mkdir -p "$LOG_DIR"

TS="$(date '+%Y-%m-%d %H:%M:%S')"
LOAD="$(cut -d' ' -f1-3 /proc/loadavg 2>/dev/null || echo "n/a")"
MEM="$(free -m 2>/dev/null | awk '/^Mem:/{printf "%s/%s MB", $3, $2}' || echo "n/a")"
DISK="$(du -sh data 2>/dev/null | cut -f1 || echo "n/a")"
PROCS="$(ps -eo comm= 2>/dev/null | wc -l)"

{
  echo "=== ${TS} ==="
  echo "load   : ${LOAD}"
  echo "memory : ${MEM}"
  echo "data   : ${DISK}"
  echo "proses : ${PROCS}"
  echo "top 5 (cpu):"
  ps -eo pcpu,pmem,comm --sort=-pcpu 2>/dev/null | head -6 | tail -5 | \
    awk '{printf "  %5s%% cpu %5s%% mem  %s\n", $1, $2, $3}'
} >> "$LOG_FILE"

echo "[OK] Resource tercatat: ${LOG_FILE}"
