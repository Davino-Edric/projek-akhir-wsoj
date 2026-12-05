# projek-akhir-wsoj

Scaffold untuk simulasi workflow kolaborasi Git dalam tim. Repository ini menyediakan aturan branch, Git hooks, dan beberapa panduan supaya setiap anggota bisa mengerjakan task di branch masing-masing lalu menggabungkannya lewat pull request.

## Isi repository

- `.githooks/`: hook untuk memeriksa pesan commit dan perubahan sebelum commit dibuat.
- `scripts/check-bash-syntax`: memeriksa sintaks file Bash yang dilacak Git atau yang sedang di-stage.
- `scripts/setup-git-hooks`: mengaktifkan hook repository di clone lokal.
- `.docs/`: dokumen referensi mini project.
- `MANUAL.md`: panduan setup dan workflow untuk kontributor.

## Persiapan

Yang dibutuhkan:

- Git.
- Bash. Di Windows, gunakan Git Bash atau WSL.
- Akses GitHub ke repository ini.

Clone repository:

```bash
git clone https://github.com/Davino-Edric/projek-akhir-wsoj.git
cd projek-akhir-wsoj
```

Aktifkan Git hooks satu kali di setiap clone:

```bash
bash scripts/setup-git-hooks
```

Pastikan konfigurasi hook sudah aktif:

```bash
git config --local --get core.hooksPath
```

Output yang diharapkan:

```text
.githooks
```

## Workflow branch

Gunakan tiga jenis branch:

| Branch | Fungsi |
|---|---|
| `main` | Versi project yang stabil |
| `dev` | Integrasi pekerjaan seluruh anggota |
| `feat/<nama-singkat>` | Branch kerja untuk satu task |

Alur kontribusi:

```text
feat/<nama-singkat> -> dev -> main
```

Feature branch dibuat dari `dev` dan pull request-nya diarahkan ke `dev`. Setelah hasil integrasi siap, maintainer mengajukan pull request dari `dev` ke `main`.

### Setup awal branch `dev`

Maintainer perlu mem-publish `dev` satu kali jika branch tersebut belum tersedia di GitHub:

```bash
git switch main
git pull --ff-only origin main
git switch -c dev
git push -u origin dev
```

Kalau branch `dev` sudah ada secara lokal, jangan gunakan `git switch -c dev` lagi. Gunakan `git switch dev`, periksa status dan riwayatnya, lalu publish dengan `git push -u origin dev` jika memang belum punya upstream dan sudah sesuai dengan `main`.

### Mulai mengerjakan task

Dari clone baru, setelah `dev` tersedia di remote:

```bash
git fetch origin
git switch --track origin/dev
git switch -c feat/<nama-singkat>
```

Untuk task berikutnya di clone yang sama:

```bash
git status --short --branch
git fetch origin
git switch dev
git pull --ff-only origin dev
git switch -c feat/<nama-singkat>
```

Ganti `<nama-singkat>` dengan nama pendek yang menjelaskan task, misalnya `feat/login-form` atau `feat/docs-cleanup`. Pastikan tidak ada perubahan lokal yang belum selesai sebelum pindah branch.

## Commit dan pull request

Stage hanya file yang memang ingin dimasukkan:

```bash
git add path/to/file
git diff --cached
```

Gunakan format pesan commit:

```text
type(scope): description
```

Tipe yang didukung hook:

- `feat`: menambahkan fitur.
- `fix`: memperbaiki masalah.
- `docs`: mengubah dokumentasi.
- `refactor`: merapikan struktur tanpa mengubah perilaku yang diharapkan.
- `test`: perubahan terkait test.
- `chore`: maintenance atau konfigurasi repository.
- `ci`: konfigurasi continuous integration.

Contoh:

```bash
git commit -m "feat(hooks): validate staged bash scripts"
git push -u origin feat/<nama-singkat>
```

Setelah push, buka pull request dari `feat/<nama-singkat>` ke `dev`. Jangan push pekerjaan fitur langsung ke `main` atau `dev`.

## Git hooks

Setelah diaktifkan, hook berjalan otomatis saat `git commit`:

- `pre-commit` memeriksa whitespace pada perubahan staged dan menjalankan `scripts/check-bash-syntax --staged`.
- `commit-msg` memeriksa format baris pertama pesan commit.

Pemeriksa Bash menggunakan `bash -n`, jadi script hanya di-parse dan tidak dijalankan. Hook adalah pemeriksaan lokal; hook tidak berjalan saat push atau ketika pull request di-merge melalui website GitHub. Setiap anggota harus menjalankan setup hooks di clone masing-masing.

Untuk panduan yang lebih lengkap dan troubleshooting, baca [`MANUAL.md`](MANUAL.md).
