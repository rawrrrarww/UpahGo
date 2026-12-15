# UpahGo

Aplikasi Android (Flutter) yang mempertemukan pekerja informal dengan pekerjaan di sekitarnya. Upah dibayar di depan lewat QRIS dan ditahan sampai pekerjaan selesai.

Fitur dan aturan bisnis ada di [docs/PRD_UpahGo.pdf](docs/PRD_UpahGo.pdf).

## Yang perlu dipasang

| Alat | Versi yang dipakai | Catatan |
|---|---|---|
| Flutter | 3.50.1 stable (Dart 3.14) | `flutter doctor` harus hijau untuk Android toolchain |
| Android Studio | terbaru | SDK 36, cmdline-tools, emulator dengan image Google Play |
| Supabase CLI | 3.4.0 | Supabase lokal |
| Docker Desktop | terbaru | Wajib menyala untuk `supabase start` |

## Menjalankan aplikasi

```sh
flutter pub get
supabase start            # butuh Docker; catat "Publishable key" dari output
cp .env.example .env      # isi SUPABASE_PUBLISHABLE_KEY
flutter run --dart-define-from-file=.env
```

Tanpa `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY`, aplikasi berhenti saat start dengan pesan yang menyebut variabel mana yang kurang.

Versi release untuk HP:

```sh
flutter run --release --dart-define-from-file=.env
```

Kunci rahasia (service role, Midtrans, model AI) tidak pernah masuk ke aplikasi atau ke Git. Daftar namanya ada di `supabase/functions/.env.example`.

## Struktur

```
lib/
  core/        tema dan token desain, router, konfigurasi, klien Supabase
  features/    satu folder per fitur: data/ (repository), logic/ (Riverpod), ui/
  l10n/        teks Bahasa Indonesia (app_id.arb); file app_localizations*.dart di-generate
supabase/
  migrations/  semua perubahan skema (SQL)
  functions/   Edge Functions (AI, Midtrans, job terjadwal)
```

## Catatan Flutter 3.50

Komponen Material sekarang berada di package `material_ui`. Pakai `import 'package:material_ui/material_ui.dart';`, bukan `package:flutter/material.dart` yang sudah deprecated. Delegate lokalisasi Material juga diambil dari `material_ui` (`GlobalMaterialLocalizations.delegates`); lihat `lib/app.dart`.
