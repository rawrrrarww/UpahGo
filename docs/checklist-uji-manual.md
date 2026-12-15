# Checklist uji manual UpahGo

Untuk uji di HP sebelum lomba. Centang `[x]` kalau lolos; kalau gagal, tulis apa yang terjadi di kolom catatan atau di bawah langkahnya.

## Persiapan

- [ ] Build dan install APK: `flutter build apk --debug --dart-define-from-file=.env` lalu `adb install -r build\app\outputs\flutter-apk\app-debug.apk`
- [ ] Siapkan 2 HP (atau 1 HP, ganti akun bergantian). Akun A = pemberi kerja, akun B = pekerja.
- [ ] Nomor uji: `+6281200000001` s/d `+6281200000003`, kode OTP `123456`.
- [ ] KTP kedua akun disetujui lewat panel admin: `flutter run -d chrome -t lib/main_admin.dart --dart-define-from-file=.env`

## 1. Daftar dan verifikasi (PRD 7.1, F-AI-01)

| No | Langkah | Hasil yang diharapkan | Lolos | Catatan |
|---|---|---|---|---|
| 1.1 | Login dengan nomor uji + OTP | Masuk ke layar foto KTP | [ ] | |
| 1.2 | Foto KTP, cek hasil baca | NIK, nama, tanggal lahir terisi; bisa dikoreksi | [ ] | |
| 1.3 | Ubah satu digit NIK lalu kirim | Status "Sedang dicek", bukan langsung terverifikasi | [ ] | |
| 1.4 | Selfie (tatap kamera, lalu senyum) | Lolos liveness | [ ] | |
| 1.5 | Chat profil: jawab nama, domisili, skill | Ringkasan profil muncul dan bisa diedit sebelum simpan | [ ] | |
| 1.6 | Coba "Isi lewat formulir" | Formulir muncul sebagai pengganti chat | [ ] | |
| 1.7 | Profil → Edit profil | Bisa mengubah profil lewat chat lagi | [ ] | |

## 2. Input suara (wajib di HP selain Xiaomi uji)

| No | Langkah | Hasil yang diharapkan | Lolos | Catatan |
|---|---|---|---|---|
| 2.1 | Tekan mic di chat profil, bicara | Teks muncul sesuai ucapan | [ ] | |
| 2.2 | Mic di Posting lowongan | Lowongan tersusun dari ucapan | [ ] | |
| 2.3 | Mic di chat | Teks masuk ke kolom pesan | [ ] | |
| 2.4 | Kirim pesan suara di chat | Rekaman terkirim dan bisa diputar di HP lawan | [ ] | |

## 3. Posting lowongan (akun A, F-AI-07, F-AI-06)

| No | Langkah | Hasil yang diharapkan | Lolos | Catatan |
|---|---|---|---|---|
| 3.1 | Ketik/ucapkan: "Butuh 2 orang bantu cuci piring di warung Sabtu jam 10 sampai 4 sore, upah 100 ribu" | AI mengisi field dan menanyakan yang kurang | [ ] | |
| 3.2 | Pilih titik lokasi di peta | Titik tersimpan | [ ] | |
| 3.3 | Cek total upah | Total = upah per orang × jumlah pekerja | [ ] | |
| 3.4 | Tulis lowongan yang minta uang dari pelamar | Ditolak atau ditahan moderasi (BR-13) | [ ] | |
| 3.5 | Lowongan daur ulang/taman | AI menyarankan label Hijau | [ ] | |
| 3.6 | Pilih "Posting saja" | Lowongan tayang | [ ] | |
| 3.7 | Edit upah lowongan yang masih Dibuka | Upah berubah | [ ] | |

## 4. Melamar dan chat (akun B, F-AI-04, F-AI-03, F-AI-05)

| No | Langkah | Hasil yang diharapkan | Lolos | Catatan |
|---|---|---|---|---|
| 4.1 | Buka beranda | Lowongan A muncul di "Untukmu" dengan alasan | [ ] | |
| 4.2 | Tandai "tidak tertarik" pada lowongan lain | Lowongan itu hilang dari daftar | [ ] | |
| 4.3 | Chat A, kirim "transfer ke rekening saya" | Muncul peringatan transaksi di luar aplikasi | [ ] | |
| 4.4 | Kirim tawaran upah | A bisa terima/tolak; upah lowongan berubah kalau diterima | [ ] | |
| 4.5 | Apply | Pratinjau CV muncul, bisa diedit, lalu terkirim | [ ] | |
| 4.6 | (Akun A) buka daftar pelamar | Pelamar terurut dengan alasan; tidak ada yang disembunyikan | [ ] | |
| 4.7 | (Akun A) buka CV PDF pelamar | PDF terbuka | [ ] | |

## 5. Pembayaran (akun A, PRD 7.4, BR-04, BR-05)

| No | Langkah | Hasil yang diharapkan | Lolos | Catatan |
|---|---|---|---|---|
| 5.1 | Terima pelamar sampai slot penuh | QRIS muncul satu kali | [ ] | |
| 5.2 | Bayar lewat simulator QRIS Midtrans Sandbox, lalu tutup aplikasi | — | [ ] | |
| 5.3 | Buka lagi setelah 1 menit | Status "Berjalan" tanpa menekan apa pun (webhook jalan) | [ ] | |
| 5.4 | (Akun B) cek notifikasi | "Upah sudah aman" | [ ] | |
| 5.5 | Coba batalkan lowongan yang sudah dibayar | Tidak bisa (BR-07) | [ ] | |
| 5.6 | Lowongan lain: biarkan QRIS lewat 10 menit | Lowongan dibatalkan, pekerja dapat notifikasi | [ ] | |

## 6. Selesai, saldo, ulasan (PRD 7.5, 7.6)

| No | Langkah | Hasil yang diharapkan | Lolos | Catatan |
|---|---|---|---|---|
| 6.1 | (Akun A) tekan "Pekerjaan Selesai" | Status Selesai | [ ] | |
| 6.2 | (Akun B) buka Saldo | Saldo bertambah sesuai upah | [ ] | |
| 6.3 | (Akun B) tarik saldo dengan nama beda dari KTP | Ditolak (BR-12) | [ ] | |
| 6.4 | Tarik saldo dengan nama sesuai KTP, ≥ Rp 50.000 | Tercatat (simulasi) | [ ] | |
| 6.5 | A mengulas B saja | Ulasan belum tampil | [ ] | |
| 6.6 | B mengulas A | Kedua ulasan tampil; rating di profil berubah | [ ] | |

## 7. Laporan dan admin (PRD 7.7)

| No | Langkah | Hasil yang diharapkan | Lolos | Catatan |
|---|---|---|---|---|
| 7.1 | Laporkan lowongan dengan foto bukti | Laporan terkirim | [ ] | |
| 7.2 | Panel admin: tindak lanjuti laporan | Pelapor dapat notifikasi hasil | [ ] | |
| 7.3 | (Akun A) klaim pekerja tidak hadir | B dapat notifikasi dan bisa membantah | [ ] | |

## 8. Notifikasi push dan lain-lain

| No | Langkah | Hasil yang diharapkan | Lolos | Catatan |
|---|---|---|---|---|
| 8.1 | Tutup aplikasi B, kirim chat dari A | Push muncul di HP B | [ ] | |
| 8.2 | Ketuk push | Membuka layar chat yang benar | [ ] | |
| 8.3 | Matikan internet, buka beranda | Lowongan dan profil tetap terbaca | [ ] | |
| 8.4 | Kirim chat saat offline, lalu nyalakan internet | Pesan terkirim otomatis | [ ] | |
| 8.5 | Ukuran huruf HP diperbesar | Tampilan tidak terpotong | [ ] | |
| 8.6 | Nyalakan TalkBack | Tombol utama terbaca | [ ] | |
