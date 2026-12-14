#!/usr/bin/env bash
# monitor.sh - catat penggunaan resource ke logs/resource.log (tahap 3)
# Jalankan manual: bash scripts/devops/monitor.sh
# Belum dipanggil otomatis dari run_pipeline.sh (file itu milik SysAdmin).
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
  # sort -k1 -rn, bukan ps --sort: --sort hanya ada di procps GNU, dan pada
  # busybox/versi lama kegagalannya tertelan 2>/dev/null sehingga daftar kosong.
  ps -eo pcpu,pmem,comm 2>/dev/null | tail -n +2 | sort -k1,1 -rn | head -5 | \
    awk '{printf "  %5s%% cpu %5s%% mem  %s\n", $1, $2, $3}'
} >> "$LOG_FILE"

echo "[OK] Resource tercatat: ${LOG_FILE}"
