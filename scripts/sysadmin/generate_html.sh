#!/usr/bin/env bash
# generate_html.sh - bangun dashboard statis dari data bersih (SysAdmin)
# Output: web_output/index.html, web_output/style.css, web_output/gempa_clean.csv
set -euo pipefail
umask 027

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

OUT_DIR="web_output"
STATUS_FILE="logs/status.txt"
LOG_FILE="logs/pipeline.log"
mkdir -p "$OUT_DIR"
chmod 755 "$OUT_DIR"

# Ubah karakter khusus HTML supaya tampil apa adanya
esc() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }

# Baca satu nilai dari logs/status.txt
get_status() { grep "^$1=" "$STATUS_FILE" 2>/dev/null | cut -d= -f2- || true; }

STATUS_RESULT="$(get_status result)"
LAST_RUN="$(get_status last_run)"
FAILED_STEP="$(get_status failed_step)"
DURATION="$(get_status duration_sec)"
STATUS_RESULT="${STATUS_RESULT:-UNKNOWN}"
LAST_RUN="${LAST_RUN:--}"
FAILED_STEP="${FAILED_STEP:--}"
DURATION="${DURATION:--}"

case "$STATUS_RESULT" in
  SUCCESS) BADGE="ok" ;;
  FAILED)  BADGE="fail" ;;
  *)       BADGE="unknown" ;;
esac

# Folder data bersih terbaru (nama folder = tanggal)
LATEST_DIR="$(ls -d data/clean/*/ 2>/dev/null | sort | tail -n 1 || true)"
LATEST_DIR="${LATEST_DIR%/}"
HAS_DATA=0
if [ -n "$LATEST_DIR" ] && [ -s "${LATEST_DIR}/gempa_clean.csv" ]; then
  HAS_DATA=1
fi

# --- style.css ---
cat > "${OUT_DIR}/style.css" <<'CSS'
:root { --bg: #0f172a; --card: #1e293b; --text: #e2e8f0; --muted: #94a3b8; --ok: #22c55e; --fail: #ef4444; --unknown: #eab308; }
* { box-sizing: border-box; }
body { margin: 0; font-family: system-ui, sans-serif; background: var(--bg); color: var(--text); line-height: 1.5; }
header { padding: 24px 32px; border-bottom: 1px solid #334155; }
header h1 { margin: 0 0 4px; font-size: 1.6rem; }
header p { margin: 0; color: var(--muted); }
main { max-width: 1000px; margin: 0 auto; padding: 24px 16px; }
section { background: var(--card); border-radius: 10px; padding: 16px 20px; margin-bottom: 20px; }
h2 { margin: 0 0 12px; font-size: 1.1rem; }
.badge { display: inline-block; padding: 2px 12px; border-radius: 999px; font-weight: 700; color: #0f172a; }
.badge.ok { background: var(--ok); }
.badge.fail { background: var(--fail); }
.badge.unknown { background: var(--unknown); }
table { width: 100%; border-collapse: collapse; font-size: 0.9rem; }
th, td { text-align: left; padding: 6px 8px; border-bottom: 1px solid #334155; }
th { color: var(--muted); }
pre { background: #0b1220; padding: 12px; border-radius: 8px; overflow-x: auto; font-size: 0.8rem; }
a { color: #38bdf8; }
.muted { color: var(--muted); }
.table-wrap { overflow-x: auto; }
CSS
chmod 644 "${OUT_DIR}/style.css"

# --- index.html ---
GENERATED="$(date '+%Y-%m-%d %H:%M:%S')"
DATA_DATE="-"
SUMMARY_HTML="Belum ada data."
ROWS_HTML=""
CSV_LINK='<span class="muted">CSV belum tersedia</span>'
if [ "$HAS_DATA" -eq 1 ]; then
  DATA_DATE="$(basename "$LATEST_DIR")"
  if [ -s "${LATEST_DIR}/summary.txt" ]; then
    SUMMARY_HTML="$(esc < "${LATEST_DIR}/summary.txt")"
  fi
  ROWS_HTML="$(awk -F'","' '
    function e(s) { gsub(/&/, "\\&amp;", s); gsub(/</, "\\&lt;", s); gsub(/>/, "\\&gt;", s); return s }
    NR > 1 && NR <= 16 {
      gsub(/^"|"$/, "", $1); gsub(/^"|"$/, "", $9)
      printf "<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>\n", e($3), e($6), e($7), e($8), e($9)
    }' "${LATEST_DIR}/gempa_clean.csv")"
  CSV_LINK='<a href="gempa_clean.csv" download>Unduh gempa_clean.csv</a>'
fi

if [ -s "$LOG_FILE" ]; then
  LOG_HTML="$(tail -n 15 "$LOG_FILE" | esc)"
else
  LOG_HTML="Belum ada log."
fi

cat > "${OUT_DIR}/index.html.tmp" <<HTML
<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="refresh" content="60">
<title>Dashboard Gempa BMKG</title>
<link rel="stylesheet" href="style.css">
</head>
<body>
<header>
<h1>Dashboard Pipeline Gempa BMKG</h1>
<p>Halaman dibuat: ${GENERATED}</p>
</header>
<main>
<section>
<h2>Status Pipeline</h2>
<p><span class="badge ${BADGE}">${STATUS_RESULT}</span></p>
<table>
<tr><th>Run terakhir</th><td>${LAST_RUN}</td></tr>
<tr><th>Tahap gagal</th><td>${FAILED_STEP}</td></tr>
<tr><th>Durasi (detik)</th><td>${DURATION}</td></tr>
</table>
</section>
<section>
<h2>Ringkasan Data (${DATA_DATE})</h2>
<pre>${SUMMARY_HTML}</pre>
</section>
<section>
<h2>Gempa Terbaru</h2>
<div class="table-wrap">
<table>
<tr><th>Waktu</th><th>Magnitude</th><th>Kedalaman (km)</th><th>Wilayah</th><th>Potensi</th></tr>
${ROWS_HTML}
</table>
</div>
</section>
<section>
<h2>Unduh Dataset</h2>
<p>${CSV_LINK}</p>
</section>
<section>
<h2>Log Pipeline (15 baris terakhir)</h2>
<pre>${LOG_HTML}</pre>
</section>
</main>
</body>
</html>
HTML

# --- selesai: salin CSV dan pindahkan hasil secara atomik ---
if [ "$HAS_DATA" -eq 1 ]; then
  cp "${LATEST_DIR}/gempa_clean.csv" "${OUT_DIR}/gempa_clean.csv.tmp"
  chmod 644 "${OUT_DIR}/gempa_clean.csv.tmp"
  mv "${OUT_DIR}/gempa_clean.csv.tmp" "${OUT_DIR}/gempa_clean.csv"
fi
chmod 644 "${OUT_DIR}/index.html.tmp"
mv "${OUT_DIR}/index.html.tmp" "${OUT_DIR}/index.html"
echo "[OK] Dashboard dibuat: ${OUT_DIR}/index.html"
