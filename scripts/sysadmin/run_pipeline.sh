#!/usr/bin/env bash
# run_pipeline.sh - orkestrasi pipeline BMKG (SysAdmin)
# Urutan: ingest -> transform -> generate_html
# Dijalankan cron sebagai user "pipeline" dari clone /opt/wsoj.
set -uo pipefail
umask 027

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT" || exit 1

LOG_DIR="logs"
LOG_FILE="${LOG_DIR}/pipeline.log"
STATUS_FILE="${LOG_DIR}/status.txt"
LOCK_FILE="${LOG_DIR}/pipeline.lock"

mkdir -p "$LOG_DIR" data

log() {
  printf '%s [%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2" >> "$LOG_FILE"
}

# Cegah dua proses berjalan bersamaan
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  log "SKIP" "Pipeline lain masih berjalan, run ini dilewati"
  exit 0
fi

START_EPOCH="$(date +%s)"
START_TS="$(date '+%Y-%m-%d %H:%M:%S')"
log "START" "Pipeline dimulai (user: $(id -un))"

# Jalankan satu tahap, catat output dan exit code ke log
run_step() {
  local name="$1"
  shift
  local out rc
  log "STEP" "Mulai: ${name}"
  out="$("$@" 2>&1)"
  rc=$?
  if [ -n "$out" ]; then
    printf '%s\n' "$out" | sed 's/^/    | /' >> "$LOG_FILE"
  fi
  if [ "$rc" -ne 0 ]; then
    log "ERROR" "${name} gagal (exit ${rc})"
    return "$rc"
  fi
  log "STEP" "Selesai: ${name}"
}

# Tulis status terakhir untuk dibaca dashboard
write_status() {
  local result="$1"
  local failed="$2"
  {
    echo "last_run=${START_TS}"
    echo "result=${result}"
    echo "failed_step=${failed}"
    echo "duration_sec=$(( $(date +%s) - START_EPOCH ))"
  } > "${STATUS_FILE}.tmp" && mv "${STATUS_FILE}.tmp" "$STATUS_FILE"
}

FAILED_STEP="-"

run_step "ingest" bash scripts/data_eng/ingest_bmkg.sh || FAILED_STEP="ingest"

if [ "$FAILED_STEP" = "-" ]; then
  run_step "transform" bash scripts/data_eng/transform_bmkg.sh || FAILED_STEP="transform"
fi

# [DEVOPS] monitoring resource + backup data bersih
# Tidak masuk hitungan FAILED_STEP: kegagalan monitoring/backup tidak boleh
# menggagalkan pipeline utama yang datanya sudah berhasil diproses.
bash scripts/devops/monitor.sh || log "WARN" "monitor gagal, lanjut"
bash scripts/devops/backup.sh || log "WARN" "backup gagal, lanjut"

if [ "$FAILED_STEP" = "-" ]; then
  write_status "SUCCESS" "-"
else
  write_status "FAILED" "$FAILED_STEP"
fi

# Selalu perbarui dashboard, supaya status gagal juga tampil
if ! run_step "generate_html" bash scripts/sysadmin/generate_html.sh; then
  FAILED_STEP="generate_html"
  write_status "FAILED" "$FAILED_STEP"
fi

if [ "$FAILED_STEP" = "-" ]; then
  log "END" "Pipeline selesai: SUCCESS"
  exit 0
fi
log "END" "Pipeline selesai: FAILED di tahap ${FAILED_STEP}"
exit 1
