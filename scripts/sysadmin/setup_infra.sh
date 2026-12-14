#!/usr/bin/env bash
set -euo pipefail

# Dokumentasi & reproduksi konfigurasi infrastruktur SysAdmin (Debian 13)
# 1. User khusus pipeline (tanpa shell interaktif)
id -u pipeline >/dev/null 2>&1 || sudo useradd -r -s /usr/sbin/nologin -d /opt/wsoj pipeline

# 2. Direktori dan isolasi hak akses /opt/wsoj
sudo mkdir -p /opt/wsoj/logs /opt/wsoj/web_output /opt/wsoj/scripts/sysadmin
sudo chown -R pipeline:pipeline /opt/wsoj
sudo chmod 750 /opt/wsoj
sudo chmod 755 /opt/wsoj/web_output
sudo chmod 640 /opt/wsoj/logs/pipeline.log 2>/dev/null || true

# 3. Crontab user pipeline (tiap 5 menit, umask 027, proteksi flock di dalam skrip)
CRON_LINE='*/5 * * * * umask 027; /opt/wsoj/scripts/sysadmin/run_pipeline.sh >> /opt/wsoj/logs/cron.out 2>&1'
(sudo -u pipeline crontab -l 2>/dev/null | grep -v 'run_pipeline.sh' || true; printf 'MAILTO=""\n%s\n' "$CRON_LINE") | sudo -u pipeline crontab -

# 4. Konfigurasi Apache VirtualHost
sudo cp config/apache/wsoj.conf /etc/apache2/sites-available/wsoj.conf
sudo a2ensite wsoj.conf
sudo apache2ctl configtest
sudo systemctl reload apache2
