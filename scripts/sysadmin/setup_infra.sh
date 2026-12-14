#!/usr/bin/env bash
set -euo pipefail

REPO_URL="${WSOJ_REPO_URL:-https://github.com/Davino-Edric/projek-akhir-wsoj.git}"
TARGET_BRANCH="${WSOJ_BRANCH:-main}"
TARGET_DIR="/opt/wsoj"

# 0. Pastikan paket dependensi sistem terpasang (apache2, jq, curl, netcat, rsync)
NC_PKG="netcat-openbsd"
if ! apt-cache show "$NC_PKG" >/dev/null 2>&1; then
  NC_PKG="netcat-traditional"
fi

MISSING_PKGS=()
for cmd in apache2ctl jq curl nc rsync; do
  case "$cmd" in
    apache2ctl) dpkg -s apache2 >/dev/null 2>&1 || MISSING_PKGS+=("apache2") ;;
    nc) command -v nc >/dev/null 2>&1 || MISSING_PKGS+=("$NC_PKG") ;;
    *) command -v "$cmd" >/dev/null 2>&1 || MISSING_PKGS+=("$cmd") ;;
  esac
done

if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
  sudo apt-get update
  sudo apt-get install -y "${MISSING_PKGS[@]}"
fi

# 1. User khusus pipeline (tanpa shell interaktif) + grup adm untuk baca log Apache
if ! id -u pipeline >/dev/null 2>&1; then
  sudo adduser --system --group --home /var/lib/pipeline --shell /usr/sbin/nologin pipeline
fi
sudo usermod -aG adm pipeline

# 2. Direktori dan isolasi hak akses /opt/wsoj (751 agar www-data bisa traverse ke web_output)
sudo install -d -o pipeline -g pipeline -m 751 "$TARGET_DIR"
if [ ! -d "$TARGET_DIR/.git" ]; then
  sudo -H -u pipeline sh -c "umask 027 && GIT_TERMINAL_PROMPT=0 git clone --branch \"$TARGET_BRANCH\" \"$REPO_URL\" \"$TARGET_DIR\""
else
  sudo -H -u pipeline git -C "$TARGET_DIR" fetch origin "$TARGET_BRANCH"
  sudo -H -u pipeline git -C "$TARGET_DIR" checkout "$TARGET_BRANCH"
  sudo -H -u pipeline git -C "$TARGET_DIR" reset --hard "origin/$TARGET_BRANCH"
fi

# Pasang git hooks di dalam /opt/wsoj setelah blok clone/reset
sudo -H -u pipeline bash -c 'cd /opt/wsoj && bash scripts/setup-git-hooks'

sudo install -d -o pipeline -g pipeline -m 750 "$TARGET_DIR/logs" "$TARGET_DIR/data"
sudo install -d -o pipeline -g pipeline -m 755 "$TARGET_DIR/web_output"
sudo chown -R pipeline:pipeline "$TARGET_DIR"
sudo chmod 751 "$TARGET_DIR"
sudo chmod 750 "$TARGET_DIR/logs" "$TARGET_DIR/data"
sudo chmod 755 "$TARGET_DIR/web_output"
sudo chmod 640 "$TARGET_DIR/logs/pipeline.log" "$TARGET_DIR/logs/cron.out" 2>/dev/null || true

# 3. Crontab user pipeline (tiap 5 menit, umask 027, log ke cron.out, proteksi flock di skrip)
CRON_LINE='*/5 * * * * umask 027; /opt/wsoj/scripts/sysadmin/run_pipeline.sh >> /opt/wsoj/logs/cron.out 2>&1'
EXISTING_CRON="$(sudo -u pipeline crontab -l 2>/dev/null | grep -v 'run_pipeline.sh' | grep -v '^MAILTO=' || true)"
{
  printf 'MAILTO=""\n'
  [ -n "$EXISTING_CRON" ] && printf '%s\n' "$EXISTING_CRON"
  printf '%s\n' "$CRON_LINE"
} | sudo -u pipeline crontab -

# 4. Konfigurasi Apache VirtualHost
sudo cp config/apache/wsoj.conf /etc/apache2/sites-available/wsoj.conf
sudo a2dissite 000-default >/dev/null 2>&1 || true
sudo a2ensite wsoj.conf
sudo apache2ctl configtest
sudo systemctl reload apache2
