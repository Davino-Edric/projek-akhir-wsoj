#!/usr/bin/env bash
set -euo pipefail

DATE_TAG="$(date +%Y-%m-%d)"
RAW_DIR="data/raw/${DATE_TAG}"
CLEAN_DIR="data/clean/${DATE_TAG}"
ARCHIVE_DIR="data/archive"

mkdir -p "$CLEAN_DIR" "$ARCHIVE_DIR"
LATEST_JSON="$(ls -t "${RAW_DIR}"/bmkg_*.json 2>/dev/null | head -n 1 || true)"
if [ -z "$LATEST_JSON" ] || [ ! -s "$LATEST_JSON" ]; then
  echo "[ERROR] File JSON mentah tidak ditemukan di ${RAW_DIR}" >&2
  exit 1
fi

CSV_OUT="${CLEAN_DIR}/gempa_clean.csv"
SUMMARY_OUT="${CLEAN_DIR}/summary.txt"

jq -r '
  (.Infogempa.gempa | if type == "array" then . else [.] end) as $items |
  ["tanggal","jam","datetime_wib","lintang","bujur","magnitude","kedalaman","wilayah","potensi"],
  ($items[] | [
    (.Tanggal // ""),
    (.Jam // ""),
    (.DateTime // ""),
    (.Lintang // ""),
    (.Bujur // ""),
    ((.Magnitude // "0") | tostring),
    ((.Kedalaman // "0") | gsub(" km"; "")),
    (.Wilayah // ""),
    (.Potensi // "")
  ]) | @csv
' "$LATEST_JSON" > "$CSV_OUT"

awk -F',' '
NR == 1 { next }
{
  gsub(/^"|"$/, "", $6)
  gsub(/^"|"$/, "", $7)
  gsub(/^"|"$/, "", $8)

  mag = $6 + 0
  depth = $7 + 0

  count++
  sum_mag += mag
  sum_depth += depth

  if (count == 1 || mag < min_mag) min_mag = mag
  if (count == 1 || mag > max_mag) max_mag = mag

  if (mag < 3.0) cat_low++
  else if (mag < 5.0) cat_med++
  else cat_high++

  if ($8 != "") wilayah_count[$8]++
}
END {
  if (count == 0) {
    print "Total Data: 0"
    exit 0
  }
  printf "Total Record Gempa : %d\n", count
  printf "Magnitude Min/Max  : %.1f / %.1f\n", min_mag, max_mag
  printf "Magnitude Rata-rata: %.2f\n", sum_mag / count
  printf "Kedalaman Rata-rata: %.1f km\n", sum_depth / count
  printf "Kategori Magnitudo : <3.0 (%d) | 3.0-4.9 (%d) | >=5.0 (%d)\n", cat_low+0, cat_med+0, cat_high+0
  print "--- Top Wilayah ---"
  for (w in wilayah_count) {
    printf "- %s: %d\n", w, wilayah_count[w]
  }
}
' "$CSV_OUT" > "$SUMMARY_OUT"

find data/raw data/clean -mindepth 1 -maxdepth 1 -type d -mtime +7 | while read -r old_dir; do
  base_name="$(basename "$old_dir")"
  parent_name="$(basename "$(dirname "$old_dir")")"
  tar -czf "${ARCHIVE_DIR}/${parent_name}_${base_name}.tar.gz" -C "$(dirname "$old_dir")" "$base_name"
  rm -rf "$old_dir"
done

echo "[OK] Transformasi selesai: $CSV_OUT dan $SUMMARY_OUT"
