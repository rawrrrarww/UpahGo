# Glosarium: istilah PRD → nama di kode

Istilah PRD (Bahasa Indonesia) dipetakan ke nama tabel, kolom, dan nilai status di database dan kode (Bahasa Inggris, `snake_case`). Sesuai AGENTS.md, teks yang dilihat pengguna tetap Bahasa Indonesia lewat file ARB.

Status: **disetujui 30 November 2026** (Milestone 2).

## Entitas

| Istilah PRD | Nama di kode | Catatan |
|---|---|---|
| User / Pengguna | `auth.users` + `profiles` | Login dikelola Supabase Auth; `profiles` 1:1 dengan `auth.users` |
| Profil | `profiles` | Data yang boleh dilihat pengguna lain |
| Domisili (titik lokasi) | `profile_locations` | Titik tepat, hanya pemilik yang bisa membaca |
| Verifikasi KTP | `private.identity_verifications` | NIK hash, tanggal lahir, path foto KTP/selfie |
| Skill | `skills` | |
| Pengalaman | `experiences` | |
| Sertifikasi | `certifications` | |
| Lowongan / Pekerjaan | `jobs` | |
| Lokasi kerja (titik peta + alamat) | `job_locations` | Hanya pemberi kerja dan pekerja yang diterima |
| Kategori pekerjaan | `job_categories` | |
| Pekerjaan Hijau | `job_categories.is_green`, `jobs.is_green` | Diturunkan dari kategori (BR-15) |
| Lamaran | `applications` | |
| Undangan (F-AI-08) | `invitations` | Struktur saja, fitur di Fase 2 |
| Chat / Pesan | `chat_threads`, `messages` | |
| Tawaran upah | `messages.kind = 'wage_offer'` | |
| Pembayaran / QRIS | `payments` | |
| Notifikasi Midtrans | `payment_events` | Untuk idempotensi webhook |
| Saldo UpahGo | `wallets` | |
| Riwayat transaksi saldo | `wallet_ledger` | Setiap mutasi uang |
| Penarikan dana | `payouts` | |
| Ulasan | `reviews` | |
| Laporan pelanggaran | `reports` | |
| Klaim tidak hadir | `no_show_claims` | BR-11 |
| Pembatasan posting | `posting_restrictions` | BR-06 |
| Statistik upah (F-AI-06) | `wage_stats` | Struktur saja, fitur di Fase 3 |
| Token notifikasi | `device_tokens` | FCM |
| Log audit | `private.audit_logs` | |
| "Tidak tertarik" (F-AI-04) | `job_dismissals` | |

## Kolom

| Istilah PRD | Nama di kode | Tipe |
|---|---|---|
| nama | `full_name` | `text` |
| no_hp | `auth.users.phone` | dikelola Auth, tidak pernah ditampilkan ke pengguna lain |
| tanggal_lahir | `birth_date` | `date` (hanya di `private.identity_verifications`) |
| nik_hash | `nik_hash` | `text`, HMAC-SHA256 dengan kunci server |
| status_verifikasi | `verification_status` | lihat Nilai status |
| status_akun | `account_status` | lihat Nilai status |
| domisili (teks) | `district_name` | kecamatan/kota |
| deskripsi | `about` / `description` | `text` |
| pendidikan | `education_level` | `text` |
| preferensi_radius | `max_distance_km` | `integer` |
| preferensi_jenis_kerja | `preferred_job_types` | `text[]` (`daily`, `contract`) |
| minat_hijau | `green_interest` | `boolean` |
| jumlah_kerja_hijau | `green_jobs_completed` | `integer` |
| tingkat (skill) | `level` | `text` |
| sumber (skill) | `source` | `chatbot`, `manual`, `verified` |
| durasi (pengalaman) | `duration_months` | `integer` |
| terverifikasi_upahgo | `verified_by_upahgo` | `boolean` |
| poster_id | `poster_id` | `uuid` → `profiles.id` |
| judul | `title` | `text` |
| kategori | `category_slug` | `text` → `job_categories.slug` |
| jumlah_pekerja | `workers_needed` | `integer` |
| tanggung_jawab[] | `responsibilities` | `text[]` |
| kualifikasi[] | `qualifications` | `text[]` |
| jenis (harian/kontrak) | `job_type` | `daily`, `contract` |
| tanggal_mulai | `start_at` | `timestamptz` |
| (waktu selesai, baru) | `end_at` | `timestamptz`, dasar hitungan 48 jam (BR-09) |
| jam_kerja | `working_hours` | `text`, mis. "08.00–16.00" |
| upah_per_orang | `wage_per_worker` | `bigint` (Rupiah utuh) |
| total upah | `total_wage` | `bigint`, dihitung otomatis |
| mode_cari_otomatis | `auto_find_workers` | `boolean` |
| subkategori_hijau | `category_slug` (kategori hijau) | |
| cv_snapshot | `cv_snapshot` | `jsonb` |
| upah_disetujui | `agreed_wage` | `bigint` |
| gelombang | `wave` | `integer` |
| peserta[] | `employer_id`, `worker_id` | satu thread per pasangan per lowongan |
| tipe (pesan) | `kind` | `text`, `voice`, `wage_offer` |
| jumlah_total | `total_amount` | `bigint` |
| biaya_layanan | `service_fee` | `bigint`, Rp 0 di prototipe |
| midtrans_order_id | `midtrans_order_id` | `text` |
| qris_ref | `qris_string` | `text` |
| expired_at | `expires_at` | `timestamptz` |
| saldo | `balance` | `bigint` |
| tujuan (payout) | `destination_*` | hanya nomor tersamar |
| dari_user / untuk_user | `reviewer_id` / `reviewee_id` | |
| peran (ulasan) | `reviewer_role` | `employer`, `worker` |
| tampil_at | `visible_at` | `timestamptz` |
| pelapor_id | `reporter_id` | |
| target_tipe / target_id | `target_type` / `target_id` | |
| bukti[] | `evidence_paths` | `text[]` (path Storage privat) |
| tindakan | `action_taken` | |
| wilayah | `region` | |
| jumlah_data | `sample_size` | |
| median, p25, p75 | `median_wage`, `p25_wage`, `p75_wage` | `bigint` |

## Nilai status

| Istilah PRD | Nilai di kode |
|---|---|
| **Status verifikasi:** belum, Perlu ditinjau manual, Terverifikasi, Ditolak | `unverified`, `pending_review`, `verified`, `rejected` |
| **Status akun:** aktif, ditangguhkan, diblokir | `active`, `suspended`, `banned` |
| **Status lowongan:** Draf, Dibuka, Menunggu Pembayaran, Berjalan, Selesai, Dibatalkan, Kedaluwarsa | `draft`, `open`, `awaiting_payment`, `in_progress`, `completed`, `cancelled`, `expired` |
| **Status lamaran:** dikirim, diterima, ditolak, batal | `submitted`, `accepted`, `rejected`, `withdrawn` |
| **Status kerja per pekerja** (baru) | `not_started`, `working`, `completed`, `no_show_claimed`, `released`, `refunded` |
| **Status undangan:** terkirim, dilihat, diterima, ditolak | `sent`, `seen`, `accepted`, `rejected` |
| **Status pembayaran:** menunggu, dibayar, kedaluwarsa, dikembalikan | `pending`, `paid`, `expired`, `refunded` |
| **Status penarikan** | `requested`, `processing`, `paid`, `failed` |
| **Status laporan** | `open`, `in_review`, `actioned`, `dismissed` |
| **Tindakan laporan:** peringatan, penurunan visibilitas, penangguhan, blokir permanen | `warning`, `visibility_reduced`, `suspended`, `banned`, `none` |
| **Kategori laporan:** penipuan, permintaan uang, pelecehan, pekerjaan ilegal, pekerja anak, identitas palsu, upah tidak sesuai, upah tidak dicairkan, salah label Hijau, lainnya | `fraud`, `money_request`, `harassment`, `illegal_work`, `child_labor`, `fake_identity`, `wage_mismatch`, `wage_not_released`, `green_mislabel`, `other` |
| **Status klaim tidak hadir** | `open`, `rebutted`, `upheld`, `dismissed` |
