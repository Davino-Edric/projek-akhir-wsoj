# projek-akhir-wsoj

Mini Project Workshop Sistem Operasi dan Jaringan: pipeline data gempa BMKG end-to-end
beserta portal data statis yang disajikan dari server sendiri.

Alurnya: ambil data gempa dari API publik BMKG, bersihkan dan ringkas dengan pipeline
Linux, simpan per tanggal, arsipkan data lama, cadangkan hasil bersih, lalu sajikan
dashboard HTML/CSS lewat Apache. Seluruh kode dikelola dengan Git: alur branch,
Git hooks, tagging rilis, dan hook `post-merge` yang menjalankan ulang pipeline setiap
`main` diperbarui.

## Isi repository

| Path | Isi |
|---|---|
| `.docs/` | dokumen ketentuan mini project (PDF) dan `.docs/manual/MANUAL.md` |
| `.githooks/` | hook `pre-commit`, `commit-msg`, `post-merge` |
| `scripts/data_eng/` | `ingest_bmkg.sh` (ambil data + cek jaringan), `transform_bmkg.sh` (CSV + ringkasan + arsip) |
| `scripts/sysadmin/` | `run_pipeline.sh` (orkestrasi), `generate_html.sh` (dashboard), `setup_infra.sh` (infrastruktur Debian) |
| `scripts/devops/` | `monitor.sh` (log resource), `backup.sh` (rsync) |
| `scripts/check-bash-syntax` | pemeriksa sintaks Bash untuk file tracked atau staged |
| `scripts/setup-git-hooks` | mengaktifkan hook di clone lokal |
| `config/apache/wsoj.conf` | VirtualHost Apache yang menyajikan `web_output/` |
| `.github/workflows/pages.yml` | GitHub Actions: jalankan pipeline lalu publikasikan dashboard ke GitHub Pages |

## Alur pipeline

```
ingest -> transform -> monitor -> backup -> generate_html
```

| Tahap | Skrip | Keluaran |
|---|---|---|
| Ingestion | `scripts/data_eng/ingest_bmkg.sh` | `data/raw/<tanggal>/bmkg_<waktu>.json`, `access_<waktu>.log` bila access log Apache terbaca |
| Transformasi | `scripts/data_eng/transform_bmkg.sh` | `data/clean/<tanggal>/gempa_clean.csv`, `summary.txt`; arsip data > 7 hari ke `data/archive/` |
| Monitoring | `scripts/devops/monitor.sh` | `logs/resource.log` (load, memori, ukuran data, 5 proses CPU teratas) |
| Backup | `scripts/devops/backup.sh` | `backups/clean/`, atau remote lewat `WSOJ_BACKUP_REMOTE` (rsync via SSH) |
| Dashboard | `scripts/sysadmin/generate_html.sh` | `web_output/index.html`, `style.css`, `gempa_clean.csv` |

`scripts/sysadmin/run_pipeline.sh` menjalankan semuanya berurutan, memakai `flock` agar
tidak ada dua run bersamaan, mencatat log ke `logs/pipeline.log`, dan menulis status
terakhir ke `logs/status.txt` (`result=SUCCESS` / `FAILED`). Kegagalan monitoring atau
backup hanya dicatat `WARN` dan tidak menggagalkan pipeline utama.

Semua keluaran (`data/`, `logs/`, `web_output/`, `backups/`) diabaikan `.gitignore`.

## Persiapan

Yang dibutuhkan: Git, Bash, `curl`, `jq`, `nc`, `rsync`, `flock` (util-linux).

```bash
git clone https://github.com/Davino-Edric/projek-akhir-wsoj.git
cd projek-akhir-wsoj
bash scripts/setup-git-hooks
```

Jalankan pipeline:

```bash
bash scripts/sysadmin/run_pipeline.sh
```

## Deployment (Debian VM)

Sekali di VM Debian, sebagai user dengan sudo:

```bash
bash scripts/sysadmin/setup_infra.sh
```

Skrip ini membuat user `pipeline`, meng-clone repo ke `/opt/wsoj`, memasang Git hooks,
mengatur hak akses, memasang cron tiap 5 menit, dan mengaktifkan vhost Apache
(`config/apache/wsoj.conf`) yang menyajikan `/opt/wsoj/web_output`.

Dashboard: `http://localhost/` — setelah pipeline jalan sekali (manual atau cron).

GitHub Pages: <https://davino-edric.github.io/projek-akhir-wsoj/> — dibangun oleh
`.github/workflows/pages.yml` (push ke `main`, jadwal 30 menit, `workflow_dispatch`).

## Workflow branch

| Branch | Fungsi |
|---|---|
| `main` | versi stabil, hanya menerima pull request dari `dev` |
| `dev` | integrasi pekerjaan seluruh anggota |
| `feat/<nama-singkat>` | branch kerja untuk satu task |

```text
feat/<nama-singkat> -> dev -> main
```

Feature branch dibuat dari `dev` dan PR-nya diarahkan ke `dev`. Setelah seluruh
pekerjaan tim lolos `dev`, maintainer mengajukan PR `dev` -> `main`.

Mulai task baru:

```bash
git fetch origin
git switch dev
git pull --ff-only origin dev
git switch -c feat/<nama-singkat>
```

## Commit dan pull request

Format pesan commit:

```text
type(scope): description
```

Tipe yang didukung: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, `ci`.
Tambahkan `!` sebelum `:` untuk breaking change, misalnya `feat(api)!: hapus endpoint lama`.

```bash
git add path/to/file
git commit -m "feat(hooks): validate staged bash scripts"
git push -u origin feat/<nama-singkat>
```

Buka PR dari `feat/<nama-singkat>` ke `dev`. Jangan push pekerjaan fitur langsung ke
`main` atau `dev`.

## Git hooks

Aktifkan sekali di setiap clone dengan `bash scripts/setup-git-hooks`.

- `pre-commit` memeriksa whitespace pada perubahan staged dan menjalankan
  `scripts/check-bash-syntax --staged`.
- `commit-msg` memeriksa format baris pertama pesan commit.
- `post-merge` berjalan setelah merge; hanya aktif di `main`, menjalankan
  `scripts/sysadmin/run_pipeline.sh` sehingga dashboard ikut diperbarui.

`check-bash-syntax` memakai `bash -n`: hanya mem-parse, tidak menjalankan script. Mode
`--staged` memeriksa isi index, `--all` memeriksa file tracked.

Hook adalah pemeriksaan lokal. Hook tidak berjalan saat push atau saat pull request
di-merge lewat website GitHub, dan bisa dilewati dengan `--no-verify` (jangan dipakai
untuk menyembunyikan pemeriksaan yang gagal).

## Rilis

Setelah PR `dev` -> `main` di-merge, buat tag di `main`:

```bash
git switch main
git pull --ff-only origin main
git tag -a v1.1.0 -m "v1.1.0 - rilis final"
git push origin v1.1.0
```

Rilis yang ada: `v1.0.0` (pipeline, dashboard, hooks) dan `v1.1.0` (workflow GitHub Pages).

## Panduan lengkap

Untuk setup, workflow, dan troubleshooting yang lebih lengkap, baca
[`.docs/manual/MANUAL.md`](.docs/manual/MANUAL.md).
