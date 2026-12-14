# Panduan Repo

Panduan ini menjelaskan cara menyiapkan clone repo, mengaktifkan Git hooks, mulai kerja di branch sendiri, lalu berkolaborasi lewat pull request. Panduan ini ditujukan buat semua orang yang memakai dan merawat repo.

## 1. Isi dan fungsi repo

Repo ini adalah scaffold sederhana untuk kolaborasi Git. Isinya:

- Git hooks yang disimpan di `.githooks/`.
- Pemeriksaan format pesan commit melalui hook `commit-msg`.
- Pemeriksaan whitespace dan sintaks Bash pada file yang di-stage melalui hook `pre-commit`.
- Utility untuk memeriksa sintaks Bash di dalam `scripts/`.
- Script untuk mengaktifkan Git hooks di setiap clone lokal.

Repo ini bukan aplikasi, tidak punya pipeline deployment, test suite otomatis, atau sistem CI/CD. Fitur seperti itu bisa ditambahkan nanti kalau memang sudah ada kebutuhan yang jelas.

## 2. Yang perlu disiapkan

Kamu perlu:

- Git.
- Bash.
- Akses ke repo GitHub menggunakan akun GitHub-mu sendiri.

Kalau memakai Windows, gunakan lingkungan yang menyediakan Bash, misalnya Git Bash atau WSL. Jalankan semua shell script dari lingkungan Bash tersebut.

### 2.1 Atur identitas Git

Sebelum membuat commit pertama, atur nama dan email yang akan tercatat di commit:

```bash
git config --global user.name "Nama Kamu"
git config --global user.email "email@example.com"
```

Gunakan email yang terhubung dengan akun GitHub-mu agar commit bisa dikaitkan dengan akun yang benar.

Cek hasilnya:

```bash
git config --global --get user.name
git config --global --get user.email
```

Pengaturan `--global` berlaku untuk user dan environment tempat perintah dijalankan. Jadi, kalau Git dijalankan dari Debian VM, lakukan konfigurasi di dalam VM. Kalau Git dijalankan langsung dari Fedora atau Windows, lakukan konfigurasi di environment tersebut. Konfigurasi di host tidak otomatis berlaku di VM guest.

Nama dan email Git hanya mengatur identitas commit, bukan login atau autentikasi untuk push ke GitHub. Autentikasi GitHub tetap perlu disiapkan secara terpisah.

## 3. Setup pertama kali

### 3.1 Clone repo

Gunakan URL repo yang diberikan maintainer:

```bash
git clone <repository-url>
cd <nama-folder-repo>
```

### 3.2 Aktifkan Git hooks

Jalankan perintah ini sekali di setiap clone lokal:

```bash
bash scripts/setup-git-hooks
```

Script setup akan:

1. Memastikan kamu sedang berada di dalam Git repository.
2. Memeriksa apakah file hook dan helper yang dibutuhkan tersedia.
3. Memberikan permission executable ke hook dan helper script.
4. Mengatur clone ini agar Git memakai `.githooks/` melalui konfigurasi lokal `core.hooksPath`.

Cek apakah konfigurasinya sudah aktif:

```bash
git config --local --get core.hooksPath
```

Output yang diharapkan:

```text
.githooks
```

Pengaturan ini hanya berlaku untuk clone lokal yang sedang kamu pakai. Setiap anggota tim harus menjalankan setup di perangkat masing-masing. Pengaturan `core.hooksPath` disimpan di `.git/config`, jadi tidak ikut tersimpan atau terbawa lewat GitHub.

Kalau perintah verifikasi tidak mengeluarkan apa pun, berarti hooks belum dikonfigurasi di clone tersebut. Jalankan ulang script setup dan baca pesan error yang muncul.

> Catatan untuk maintainer: daftar file yang diperiksa installer dan daftar file yang diberi permission harus selalu sesuai dengan isi scaffold. Hapus referensi ke hook atau helper yang sudah tidak dipakai.

## 4. Aturan branch

Pakai tiga jenis branch:

| Branch | Fungsi |
|---|---|
| `main` | Versi project yang stabil |
| `dev` | Tempat menggabungkan pekerjaan tim |
| `feat/<nama-singkat>` | Tempat masing-masing orang mengerjakan task |

Alurnya: `feat/*` → `dev` → `main`. Pekerjaan fitur masuk ke `dev` lewat pull request. Kalau hasil integrasi sudah siap, maintainer mengajukan pull request dari `dev` ke `main`. Hindari commit langsung ke `main` atau `dev`.

### Mulai kerja

Maintainer perlu membuat branch `dev` di GitHub satu kali jika belum ada:

```bash
git switch main
git pull --ff-only origin main
git switch -c dev
git push -u origin dev
```

Setiap anggota tim, setelah clone repo dan mengaktifkan hooks, jalankan:

```bash
git fetch origin
git switch --track origin/dev
git switch -c feat/<nama-singkat>
```

Untuk task berikutnya di clone yang sama, mulai dari `dev` yang sudah diperbarui:

```bash
git status --short --branch
git switch dev
git pull --ff-only origin dev
git switch -c feat/<nama-singkat>
```

Ganti `<nama-singkat>` dengan nama pendek yang menggambarkan task, misalnya `feat/login-form` atau `feat/docs-cleanup`.

Sebelum pindah branch, pastikan tidak ada perubahan lokal yang belum selesai. Kalau `origin/dev` belum ada, minta maintainer membuatnya dulu. Kalau branch tujuan sudah ada, pindah ke branch tersebut dengan `git switch <nama-branch>`; jangan membuat branch duplikat.

## 5. Mengubah file dan membuat commit

Kerjakan perubahan di branch `feat/<nama-singkat>`. Usahakan satu commit berisi satu perubahan logis yang jelas.

### 5.1 Stage file yang memang ingin di-commit

Lebih aman menyebutkan path file secara spesifik:

```bash
git add path/to/file1 path/to/file2
git status --short
```

Hindari langsung men-stage semua file tanpa diperiksa. Lihat dulu perubahan yang akan masuk ke commit:

```bash
git diff --cached
```

### 5.2 Format pesan commit

Hook `commit-msg` mengharuskan baris pertama pesan commit memakai format:

```text
type(scope): deskripsi
```

Bagian scope boleh tidak ditulis. Tipe yang diterima:

- `feat`: menambahkan fitur.
- `fix`: memperbaiki masalah.
- `docs`: mengubah dokumentasi.
- `refactor`: merapikan struktur tanpa mengubah perilaku yang diharapkan.
- `test`: mengubah test, kalau repo nantinya menambahkan test.
- `chore`: maintenance atau konfigurasi repo.
- `ci`: konfigurasi continuous integration, kalau nanti memang ditambahkan.

Tambahkan `!` sebelum `:` untuk menandai breaking change, misalnya `feat(api)!: hapus endpoint lama`.

Contoh:

```text
feat(hooks): validate staged bash scripts
fix(setup): handle a missing hook directory
docs: clarify the feature branch workflow
chore: normalize shell script line endings
```

Buat commit dengan:

```bash
git commit -m "feat(scope): describe the change"
```

Git hooks akan berjalan otomatis hanya setelah diaktifkan di clone lokalmu.

## 6. Apa yang terjadi saat membuat commit?

Kalau hooks sudah aktif, Git menjalankan pemeriksaan berikut saat kamu memakai `git commit`:

1. `.githooks/pre-commit` berjalan sebelum commit dibuat.
   - `git diff --cached --check` memeriksa whitespace yang bermasalah pada perubahan yang di-stage.
   - `scripts/check-bash-syntax --staged` memeriksa sintaks file Bash yang di-stage menggunakan `bash -n`.
2. `.githooks/commit-msg` memeriksa baris pertama pesan commit yang akan dipakai.
3. `.githooks/post-merge` berjalan setelah merge, bukan saat commit. Hook ini hanya memicu pipeline kalau branch yang aktif adalah `main`, dan tidak berjalan ketika pull request di-merge lewat website GitHub.
4. Kalau semua hook berhasil, Git bisa membuat commit. Kalau salah satu hook gagal, Git menolak commit dan menampilkan masalahnya.

Kalau `git pull` menghasilkan "Already up to date", hook tidak dipanggil karena tidak ada commit baru. Pipeline bisa dijalankan langsung dengan `bash scripts/sysadmin/run_pipeline.sh`.

Pemeriksa sintaks Bash hanya membaca dan mem-parse script. Script yang diperiksa tidak dijalankan. Mode `--staged` membaca versi file yang ada di Git index, yaitu versi yang nantinya akan masuk ke commit.

Kamu juga bisa menjalankan pemeriksaan sintaks secara manual:

```bash
scripts/check-bash-syntax --all
```

Perintah ini memeriksa script Bash yang dilacak Git. Jalankan kalau ingin memeriksa lebih luas, tetapi hasilnya bukan pengganti untuk membaca dan memahami isi script.

Hooks adalah penjaga lokal. Hooks tidak berjalan saat kamu mengedit file, men-stage file, push branch, atau merge pull request lewat website GitHub. Hooks juga bisa dilewati dengan opsi Git `--no-verify`; jangan gunakan opsi itu hanya untuk menyembunyikan pemeriksaan yang gagal.

Scaffold ini memang tidak mewajibkan automated test suite. Kalau nanti project membutuhkan test atau CI, dokumentasikan alur barunya sebelum menjadikannya kewajiban.

## 7. Push feature branch

Saat pertama kali mengirim branch ke GitHub, gunakan:

```bash
git push -u origin feat/<nama-singkat>
```

Opsi `-u` mengatur agar branch lokal mengikuti branch remote dengan nama yang sama. Push berikutnya biasanya cukup:

```bash
git push
```

Sebelum push, pastikan kamu berada di feature branch yang benar:

```bash
git branch --show-current
git status --short --branch
```

Untuk pekerjaan fitur sehari-hari, jangan push langsung ke `main` atau `dev`.

## 8. Membuat dan menyelesaikan pull request

1. Push feature branch ke GitHub.
2. Buat pull request dengan feature branch sebagai source dan `dev` sebagai target.
3. Jelaskan tujuan perubahan, bagian penting yang diubah, dan pemeriksaan manual yang sudah dilakukan.
4. Tinjau diff dan tanggapi masukan yang diberikan.
5. Merge setelah maintainer menerima perubahan tersebut.

Setelah pekerjaan fitur masuk ke `dev`, maintainer menentukan kapan hasil integrasi siap masuk ke `main`. Proses ini diajukan lewat pull request terpisah yang menargetkan `main`.

Jangan langsung menghapus branch atau mengubah shared history hanya karena pull request sudah di-merge. Pastikan dulu perubahan memang sudah ada di branch target yang benar.

## 9. Menandai versi rilis

Setelah pull request dari `dev` ke `main` di-merge, buat tag versi di `main`:

```bash
git tag -a v1.0.0 -m "Rilis v1.0.0"
git push origin v1.0.0
```

Tag menandai commit yang benar-benar dirilis, jadi dibuat setelah merge, bukan sebelumnya.

## 10. Mengatasi masalah umum

### Hooks tidak berjalan

Periksa konfigurasi lokal:

```bash
git config --local --get core.hooksPath
```

Output yang benar:

```text
.githooks
```

Kalau hasilnya kosong atau salah, jalankan ulang:

```bash
bash scripts/setup-git-hooks
```

Cek juga executable permission:

```bash
ls -l .githooks scripts
```

### Pesan commit ditolak

Baca baris pertama pesan error, lalu cocokkan pesan commit dengan format `type(scope): deskripsi`. Gunakan salah satu tipe yang didukung. Jangan melewati hook hanya supaya commit berhasil dibuat.

### Pre-commit menolak whitespace

Periksa perubahan yang sudah di-stage:

```bash
git diff --cached --check
git diff --cached
```

Perbaiki baris yang dilaporkan, stage ulang file yang sudah diperbaiki, lalu coba commit lagi.

### Pre-commit menolak sintaks Bash

Jalankan pemeriksanya langsung:

```bash
scripts/check-bash-syntax --staged
```

Periksa file dan baris yang dilaporkan. Ingat, pemeriksaan ini membaca versi yang sudah di-stage. Setelah memperbaiki file, stage kembali perubahannya sebelum mencoba commit lagi.

### Branch tidak ditemukan

Perbarui referensi branch dari remote:

```bash
git fetch --prune origin
```

Lihat daftar remote branch:

```bash
git branch -r
```

Kalau `origin/dev` belum ada, minta maintainer membuat branch integrasi tersebut. Jangan mengganti basis feature branch menjadi `main` tanpa persetujuan.

### Git bilang working tree belum bersih

Periksa kondisinya sebelum melakukan apa pun:

```bash
git status --short --branch
git diff
git diff --cached
```

Jangan menjalankan `reset --hard`, `clean`, atau perintah restore hanya untuk menghilangkan peringatan. Amankan perubahan yang ada dan tentukan penanganannya dengan sengaja.

## 11. Ringkasan perintah

### Clone pertama kali

```bash
git clone <repository-url>
cd <nama-folder-repo>
git config --global user.name "Nama Kamu"
git config --global user.email "email@example.com"
bash scripts/setup-git-hooks
git fetch origin
git switch --track origin/dev
git switch -c feat/<nama-singkat>
```

### Memulai task baru dari clone yang sudah ada

```bash
git status --short --branch
git fetch origin
git switch dev
git pull --ff-only origin dev
git switch -c feat/<nama-singkat>
```

### Commit dan push

```bash
git status --short
git add path/to/changed-file
git diff --cached
git commit -m "type(scope): describe the change"
git push -u origin feat/<nama-singkat>
```

### Yang perlu diingat

- Mulai pekerjaan fitur dari `dev`.
- Kerjakan task di branch `feat/*` milikmu sendiri.
- Arahkan pull request feature branch ke `dev`.
- Jaga `main` tetap stabil dan lakukan integrasi lewat pull request.
- Aktifkan hooks sekali di setiap clone.
- Atur identitas Git di setiap environment tempat kamu menjalankan Git.
- Periksa perubahan sebelum mengirimkannya.
- Jaga pekerjaan lokal. Jangan mengubah atau membuang Git history sembarangan.
