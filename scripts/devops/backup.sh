#!/usr/bin/env bash
# backup.sh - cadangkan data bersih via rsync (tahap 3)
#
# Lokal (default):
#   bash scripts/devops/backup.sh
#   -> data/clean/ disalin ke backups/clean/
#
# Remote via SSH key-based:
#   WSOJ_BACKUP_REMOTE="pipeline@10.0.2.15:/srv/backup/wsoj/" bash scripts/devops/backup.sh
#   -> butuh SSH key sudah terpasang (ssh-copy-id), tanpa password
#
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT" || exit 1

SRC="data/clean/"
LOCAL_DEST="${WSOJ_BACKUP_DIR:-backups/clean}"
REMOTE_DEST="${WSOJ_BACKUP_REMOTE:-}"
LOG_FILE="logs/backup.log"

mkdir -p logs

log() {
    printf '%s [%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2" >> "$LOG_FILE"
}

if [ ! -d "$SRC" ]; then
    echo "[ERROR] ${SRC} belum ada, jalankan pipeline dulu" >&2
    log "ERROR" "${SRC} tidak ditemukan"
    exit 1
fi

COUNT="$(find "$SRC" -type f 2>/dev/null | wc -l)"
if [ "$COUNT" -eq 0 ]; then
    echo "[ERROR] ${SRC} kosong, tidak ada yang dicadangkan" >&2
    log "ERROR" "${SRC} kosong"
    exit 1
fi

if [ -n "$REMOTE_DEST" ]; then
    TARGET="$REMOTE_DEST"
    SSH_OPT="-e ssh"
    echo "[INFO] Backup ke remote: ${TARGET}"
else
    TARGET="$LOCAL_DEST"
    SSH_OPT=""
    mkdir -p "$LOCAL_DEST"
    echo "[INFO] Backup ke lokal: ${TARGET}"
fi

log "START" "rsync ${SRC} -> ${TARGET} (${COUNT} file)"

# Tanpa --delete: arsip lama di tujuan tidak boleh terhapus hanya karena
# tidak ada di data/clean/ hari ini. Backup harus menambah, bukan mencerminkan.
if rsync -az $SSH_OPT "$SRC" "$TARGET" >> "$LOG_FILE" 2>&1; then
    echo "[OK] Backup selesai: ${TARGET} (${COUNT} file)"
    log "OK" "backup selesai, ${COUNT} file"
    exit 0
else
    echo "[ERROR] rsync gagal, cek ${LOG_FILE}" >&2
    log "ERROR" "rsync gagal"
    exit 1
fi
