// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'UpahGo';

  @override
  String get commonRetry => 'Coba lagi';

  @override
  String get commonContinue => 'Lanjut';

  @override
  String get commonSignOut => 'Keluar';

  @override
  String get commonLoading => 'Memuat…';

  @override
  String get loadingStatusError => 'Data akun belum bisa dimuat.';

  @override
  String get welcomeTagline => 'Kerja dekat rumah,\nupah pasti dibayar.';

  @override
  String get welcomePhoneButton => 'Masuk dengan nomor HP';

  @override
  String get welcomeGoogleButton => 'Masuk dengan Google';

  @override
  String get welcomeAgeNote => 'Khusus 18 tahun ke atas.';

  @override
  String get phoneTitle => 'Nomor HP kamu';

  @override
  String get phoneFieldLabel => 'Nomor HP';

  @override
  String get phoneFieldHint => '812 3456 7890';

  @override
  String get phoneInvalid => 'Nomor HP belum benar. Contoh: 0812 3456 7890';

  @override
  String get phoneSendButton => 'Kirim kode';

  @override
  String get phonePrivacyNote =>
      'Nomor kamu tidak pernah ditampilkan ke orang lain.';

  @override
  String get otpTitle => 'Masukkan kode';

  @override
  String otpSentTo(String phone) {
    return 'Kode 6 angka dikirim ke $phone';
  }

  @override
  String get otpFieldLabel => 'Kode';

  @override
  String get otpInvalidLength => 'Kode harus 6 angka.';

  @override
  String get otpVerifyButton => 'Masuk';

  @override
  String get otpResend => 'Kirim ulang kode';

  @override
  String otpResendIn(int seconds) {
    return 'Kirim ulang dalam $seconds detik';
  }

  @override
  String get otpResent => 'Kode baru sudah dikirim.';

  @override
  String get authErrorCancelled => 'Login dibatalkan.';

  @override
  String get authErrorInvalidCode => 'Kode salah atau sudah kedaluwarsa.';

  @override
  String get authErrorTooManyAttempts =>
      'Terlalu sering mencoba. Tunggu sebentar, lalu coba lagi.';

  @override
  String get authErrorNetwork => 'Internet bermasalah. Coba lagi.';

  @override
  String get authErrorUnknown => 'Ada masalah. Coba lagi.';

  @override
  String verifyStepLabel(int step, int total) {
    return 'Langkah $step dari $total';
  }

  @override
  String get ktpTitle => 'Foto KTP kamu';

  @override
  String get ktpWhy => 'Supaya pemberi kerja dan pekerja sama-sama aman.';

  @override
  String get ktpTipLight => 'Taruh di tempat terang';

  @override
  String get ktpTipFlat => 'KTP utuh, tidak terpotong';

  @override
  String get ktpTipReadable => 'Semua tulisan terbaca';

  @override
  String get ktpTakePhoto => 'Foto KTP';

  @override
  String get ktpReading => 'Membaca KTP…';

  @override
  String get ktpCameraError => 'Kamera tidak bisa dibuka. Coba lagi.';

  @override
  String get ktpReadPartial =>
      'Sebagian data belum terbaca. Isi yang kosong, ya.';

  @override
  String get reviewTitle => 'Cek data KTP';

  @override
  String get reviewHint => 'Ubah kalau ada yang salah.';

  @override
  String get reviewKtpPhotoLabel => 'Foto KTP kamu';

  @override
  String get reviewRetake => 'Foto ulang';

  @override
  String get reviewNikLabel => 'NIK';

  @override
  String get reviewNikError => 'NIK harus 16 angka.';

  @override
  String get reviewNameLabel => 'Nama lengkap';

  @override
  String get reviewNameError => 'Isi nama sesuai KTP.';

  @override
  String get reviewBirthDateLabel => 'Tanggal lahir';

  @override
  String get reviewBirthDatePick => 'Pilih tanggal';

  @override
  String get reviewBirthDateError => 'Pilih tanggal lahir.';

  @override
  String get reviewBirthDateFuture => 'Tanggal lahir belum benar.';

  @override
  String get selfieTitle => 'Foto wajah kamu';

  @override
  String get selfieTipFace => 'Wajah terlihat jelas';

  @override
  String get selfieTipNoMask => 'Tanpa masker dan kacamata hitam';

  @override
  String get selfieSimulationNote =>
      'Dua foto untuk memastikan wajahmu asli. Pencocokan dengan foto KTP masih simulasi (versi uji coba).';

  @override
  String get selfieTakePhoto => 'Foto wajah & kirim';

  @override
  String get selfieSending => 'Mengirim data…';

  @override
  String get verifyErrorNikTaken => 'NIK ini sudah dipakai akun lain.';

  @override
  String get verifyErrorInvalid =>
      'Data belum lengkap. Cek lagi data KTP kamu.';

  @override
  String get verifyErrorNetwork => 'Internet bermasalah. Coba lagi.';

  @override
  String get verifyErrorUnknown => 'Data belum terkirim. Coba lagi.';

  @override
  String get resultVerifiedTitle => 'Akun kamu sudah terverifikasi';

  @override
  String get resultVerifiedBody =>
      'Sekarang kamu bisa cari kerja dan pasang lowongan.';

  @override
  String get resultPendingTitle => 'Data kamu sedang dicek';

  @override
  String get resultPendingBody =>
      'Biasanya tidak lama. Sambil menunggu, kamu bisa lihat-lihat lowongan.';

  @override
  String get resultRejectedTitle => 'Maaf, umur kamu belum 18 tahun';

  @override
  String get resultRejectedBody =>
      'UpahGo hanya untuk pengguna 18 tahun ke atas.';

  @override
  String obProgressLabel(int step, int total) {
    return 'Langkah $step dari $total';
  }

  @override
  String get obQName => 'Halo! Namamu sudah benar?';

  @override
  String get obQNameEmpty => 'Halo! Siapa namamu?';

  @override
  String get obNameLabel => 'Nama';

  @override
  String get obQDistrict => 'Kamu tinggal di kecamatan dan kota mana?';

  @override
  String get obDistrictLabel => 'Kecamatan, kota';

  @override
  String get obUseLocation => 'Pakai lokasiku';

  @override
  String get obLocationSaved => 'Titik lokasi tersimpan';

  @override
  String get obLocationFailed =>
      'Lokasi tidak bisa diambil. Tanpa titik lokasi, jarak lowongan tidak bisa dihitung.';

  @override
  String get obQConsent =>
      'Boleh ceritamu diproses layanan AI untuk menyusun profil?';

  @override
  String get obConsentDetail =>
      'Yang dikirim hanya jawabanmu tentang kerja dan keahlian. Nama, NIK, nomor HP, dan lokasi dari profilmu tidak ikut dikirim.';

  @override
  String get obConsentAccept => 'Setuju';

  @override
  String get obQExperience =>
      'Ceritakan pekerjaan yang pernah kamu lakukan. Contoh: \"3 tahun jadi ART, bisa masak dan setrika.\"';

  @override
  String get obQSkills => 'Ini keahlianmu. Ada lagi?';

  @override
  String get obQAbout => 'Ceritakan sedikit tentang dirimu.';

  @override
  String get obQEducation => 'Pendidikan terakhirmu apa?';

  @override
  String get obQCertification => 'Punya sertifikat? Tulis namanya.';

  @override
  String get obAnswerLabel => 'Tulis di sini';

  @override
  String get obAddSkillLabel => 'Keahlian lain';

  @override
  String get obSend => 'Kirim';

  @override
  String get obSpeak => 'Bicara';

  @override
  String get obStopSpeaking => 'Selesai';

  @override
  String get obSpeechUnavailable => 'Suara belum bisa dipakai. Ketik saja, ya.';

  @override
  String get obSkip => 'Lewati dulu';

  @override
  String get obUseForm => 'Isi lewat formulir';

  @override
  String get obSkipped => 'Lewati dulu';

  @override
  String get obThinking => 'Sedang memahami jawabanmu…';

  @override
  String get obNotUnderstood =>
      'Belum tertangkap. Sebutkan pekerjaan atau keahlian, contoh: \"cuci baju, jaga warung\".';

  @override
  String get obAiUnavailable =>
      'AI sedang tidak bisa dipakai. Coba lagi atau isi lewat formulir.';

  @override
  String get obDailyLimit =>
      'Batas chat hari ini habis. Isi lewat formulir, ya.';

  @override
  String get obSkillRequired => 'Isi minimal satu keahlian.';

  @override
  String get obSaveFailed => 'Belum tersimpan. Cek internet, lalu coba lagi.';

  @override
  String get obSummaryTitle => 'Cek profilmu';

  @override
  String get obSummaryName => 'Nama';

  @override
  String get obSummarySkills => 'Keahlian';

  @override
  String get obSummaryExperiences => 'Pengalaman';

  @override
  String get obSummaryNoExperience => 'Belum ada.';

  @override
  String get obAddExperience => 'Tambah pengalaman';

  @override
  String get obExperienceTitle => 'Pekerjaan';

  @override
  String get obExperienceMonths => 'Lama (bulan)';

  @override
  String get obAddCertification => 'Tambah sertifikat';

  @override
  String get obSummaryCertifications => 'Sertifikat';

  @override
  String get obSummaryAbout => 'Tentang dirimu';

  @override
  String get obSummaryEducation => 'Pendidikan';

  @override
  String get obAdd => 'Tambah';

  @override
  String get obCancel => 'Batal';

  @override
  String obRemove(String item) {
    return 'Hapus $item';
  }

  @override
  String removeConfirmTitle(String item) {
    return 'Hapus $item?';
  }

  @override
  String get removeSkillBody => 'Keahlian ini tidak akan tampil di CV-mu.';

  @override
  String get removeExperienceBody =>
      'Pengalaman ini tidak akan tampil di CV-mu.';

  @override
  String get removeCertificationBody =>
      'Sertifikat ini tidak akan tampil di profilmu.';

  @override
  String get removeConfirm => 'Hapus';

  @override
  String obMonths(int months) {
    return '$months bulan';
  }

  @override
  String get obSave => 'Simpan';

  @override
  String get obIncomplete => 'Isi nama, domisili, dan minimal satu keahlian.';

  @override
  String get eduSd => 'SD';

  @override
  String get eduSmp => 'SMP';

  @override
  String get eduSmaSmk => 'SMA/SMK';

  @override
  String get eduD3 => 'D3';

  @override
  String get eduS1 => 'S1';

  @override
  String get eduOther => 'Lainnya';

  @override
  String get postFab => 'Posting';

  @override
  String get postTitle => 'Posting lowongan';

  @override
  String get postDescribe => 'Ceritakan pekerjaan yang kamu butuhkan.';

  @override
  String get postExample =>
      'Contoh: \"Butuh 2 orang cuci piring di warung, Sabtu jam 10 sampai 4 sore, Rp 100.000 per orang.\"';

  @override
  String get postUseAi => 'Susun lowongan';

  @override
  String get postHowTitle => 'Mau buat lowongan dengan cara apa?';

  @override
  String get postHowBody =>
      'Pilih yang paling mudah untukmu. Kamu tetap bisa mengecek dan mengubah semuanya sebelum diposting.';

  @override
  String get postAiChoiceBody =>
      'Ceritakan dengan suara, AI menyusun lowongannya.';

  @override
  String get postFormChoiceBody =>
      'Isi sendiri judul, waktu, tempat, dan upah.';

  @override
  String get postSectionJob => 'Pekerjaan';

  @override
  String get postSectionPlaceTime => 'Tempat dan waktu';

  @override
  String get postSectionWage => 'Pekerja dan upah';

  @override
  String get postSectionDetail => 'Tugas dan syarat';

  @override
  String get postConsent =>
      'Boleh ceritamu diproses layanan AI untuk menyusun lowongan?';

  @override
  String get postConsentDetail =>
      'Yang dikirim hanya cerita yang kamu tulis di sini. Jangan tulis nomor HP.';

  @override
  String get postNeedVerified =>
      'Akunmu belum terverifikasi. Kamu bisa posting setelah data KTP disetujui.';

  @override
  String get postThinking => 'Sedang memahami ceritamu…';

  @override
  String get postAiNothing =>
      'Belum tertangkap. Tulis jenis pekerjaannya, atau isi lewat formulir.';

  @override
  String get postPreview => 'Cek lowongan';

  @override
  String get postSubmit => 'Posting saja';

  @override
  String postIncomplete(String fields) {
    return 'Lengkapi dulu: $fields.';
  }

  @override
  String postGreenHint(String category) {
    return 'Sepertinya ini pekerjaan Hijau ($category). Pilih kalau cocok.';
  }

  @override
  String postTotal(String total) {
    return 'Total: $total';
  }

  @override
  String get postRejected =>
      'Lowongan ditolak: pelamar tidak boleh diminta membayar apa pun.';

  @override
  String get postHeldTitle => 'Lowongan sedang dicek';

  @override
  String get postHeldBody =>
      'Ada kata yang perlu diperiksa admin. Lowongan tampil setelah disetujui.';

  @override
  String get postDoneTitle => 'Lowongan sudah tayang';

  @override
  String get postDoneBody => 'Pekerja di sekitar bisa melihat dan melamar.';

  @override
  String get postRestricted =>
      'Kamu sedang tidak bisa posting karena beberapa pembayaran tidak diselesaikan.';

  @override
  String get postStartPast => 'Waktu mulai sudah lewat. Pilih waktu lain.';

  @override
  String get postFailed => 'Belum terkirim. Cek internet, lalu coba lagi.';

  @override
  String get postBackHome => 'Selesai';

  @override
  String get fieldTitle => 'Judul';

  @override
  String get fieldCategory => 'Kategori';

  @override
  String get fieldLocation => 'Lokasi kerja';

  @override
  String get fieldAddress => 'Alamat lengkap';

  @override
  String get fieldDistrict => 'Kecamatan, kota';

  @override
  String get fieldPoint => 'Pakai lokasiku sebagai titik kerja';

  @override
  String get fieldPointNote => 'Tekan saat kamu ada di tempat kerja.';

  @override
  String get fieldWorkers => 'Jumlah pekerja';

  @override
  String get fieldResponsibilities => 'Tugas (satu per baris)';

  @override
  String get fieldQualifications => 'Syarat (opsional)';

  @override
  String get fieldDescription => 'Deskripsi (opsional)';

  @override
  String get fieldJobType => 'Jenis kerja';

  @override
  String get jobTypeDaily => 'Harian';

  @override
  String get jobTypeContract => 'Kontrak';

  @override
  String get fieldDates => 'Tanggal';

  @override
  String get fieldStartDate => 'Mulai';

  @override
  String get fieldEndDate => 'Selesai';

  @override
  String get fieldHours => 'Jam kerja';

  @override
  String get fieldStartTime => 'Jam mulai';

  @override
  String get fieldEndTime => 'Jam selesai';

  @override
  String get fieldWage => 'Upah per orang';

  @override
  String get fieldChoose => 'Pilih';

  @override
  String get catHouseholdCleaning => 'Bersih rumah';

  @override
  String get catCooking => 'Masak';

  @override
  String get catChildcare => 'Jaga anak';

  @override
  String get catElderlyCare => 'Dampingi lansia';

  @override
  String get catLaundry => 'Laundry';

  @override
  String get catShopAssistant => 'Jaga toko';

  @override
  String get catEventHelper => 'Bantu acara';

  @override
  String get catMovingLabor => 'Angkat barang';

  @override
  String get catConstructionPainting => 'Tukang & cat';

  @override
  String get catWasteManagement => 'Kelola sampah';

  @override
  String get catRepairService => 'Servis & reparasi';

  @override
  String get catComposting => 'Kompos';

  @override
  String get catGreening => 'Penghijauan';

  @override
  String get catUrbanFarming => 'Kebun kota';

  @override
  String get catEnvironmentCleanup => 'Bersih lingkungan';

  @override
  String get catOther => 'Lainnya';

  @override
  String get greenLabel => 'Hijau';

  @override
  String get commonLoadError => 'Belum bisa dimuat. Cek internetmu.';

  @override
  String get navHome => 'Beranda';

  @override
  String get navWork => 'Kerjaku';

  @override
  String get navChat => 'Chat';

  @override
  String get navProfile => 'Profil';

  @override
  String get homeForYou => 'Untukmu';

  @override
  String get homeSearch => 'Cari kerja';

  @override
  String get homeRecommended => 'Rekomendasi untukmu';

  @override
  String get homeRecommendedHint => 'Cocok dengan keahlian dan pengalamanmu';

  @override
  String get homeAllJobs => 'Semua lowongan';

  @override
  String get homeCategories => 'Kategori';

  @override
  String get matchShortTag => 'Cocok';

  @override
  String get homeEmpty => 'Belum ada lowongan di sini';

  @override
  String radiusKm(int km) {
    return 'Jarak $km km';
  }

  @override
  String get radiusFilter => 'Jarak';

  @override
  String get chatHint => 'Ketik pesan';

  @override
  String get chatToday => 'Hari ini';

  @override
  String get chatYesterday => 'Kemarin';

  @override
  String get chatSearchName => 'Cari nama';

  @override
  String get chatSearchMessages => 'Cari pesan';

  @override
  String get chatSearchClose => 'Tutup pencarian';

  @override
  String get chatNoName => 'Nama tidak ditemukan.';

  @override
  String get chatNoMessage => 'Pesan tidak ditemukan.';

  @override
  String get chatSent => 'Terkirim';

  @override
  String get chatRead => 'Dibaca';

  @override
  String get profilePhotoLabel => 'Foto profil';

  @override
  String get profilePhotoChange => 'Ubah foto profil';

  @override
  String get profilePhotoFailed => 'Foto gagal disimpan. Coba lagi.';

  @override
  String get radiusAny => 'Semua jarak';

  @override
  String jobWage(String wage) {
    return '$wage / orang';
  }

  @override
  String jobDistanceKm(String km) {
    return '$km km';
  }

  @override
  String get jobDistanceUnknown => 'jarak belum diketahui';

  @override
  String jobSlots(int left, int total) {
    return '$left dari $total slot kosong';
  }

  @override
  String get jobDetailsTitle => 'Detail pekerjaan';

  @override
  String get jobNotMatched => 'Belum sesuai pengalamanmu';

  @override
  String slotBanner(int left, int total) {
    return 'Kuota tersisa: $left dari $total';
  }

  @override
  String get jobTasks => 'Tugas';

  @override
  String get jobRequirements => 'Syarat';

  @override
  String get jobNotInterested => 'Tidak tertarik';

  @override
  String get jobGone => 'Lowongan ini sudah tidak tersedia.';

  @override
  String reasonSkill(String skill) {
    return 'Cocok: $skill';
  }

  @override
  String get reasonExperience => 'Sesuai pengalamanmu';

  @override
  String get profileEdit => 'Ubah profil';

  @override
  String get errNotVerified => 'Akunmu belum terverifikasi.';

  @override
  String get errJobClosed => 'Lowongan ini sudah ditutup.';

  @override
  String get errAlreadyApplied => 'Kamu sudah melamar lowongan ini.';

  @override
  String get errWageNotConfirmed => 'Pelamar belum menyetujui upah baru.';

  @override
  String get errSlotsFull => 'Slot sudah penuh.';

  @override
  String get errNotAllowed =>
      'Tindakan ini tidak bisa dilakukan karena status lowongannya sudah berubah. Muat ulang halaman untuk melihat status terbaru.';

  @override
  String get errChatNotOpen =>
      'Kamu belum bisa memulai chat karena lowongan ini sudah tidak menerima pelamar. Tunggu pemberi kerja mengirim chat lebih dulu, lalu balas dari menu Chat.';

  @override
  String get errServerRefused =>
      'Permintaan ini ditolak sistem, bukan karena internet. Muat ulang halaman lalu coba lagi.';

  @override
  String get appSubmitted => 'Lamaran terkirim';

  @override
  String get appAccepted => 'Diterima';

  @override
  String get appRejected => 'Belum diterima';

  @override
  String get appWithdrawn => 'Dibatalkan';

  @override
  String get jobStatusDraft => 'Draf';

  @override
  String get jobStatusOpen => 'Dibuka';

  @override
  String get jobStatusAwaiting => 'Menunggu pembayaran';

  @override
  String get jobStatusInProgress => 'Berjalan';

  @override
  String get jobStatusCompleted => 'Selesai';

  @override
  String get jobStatusCancelled => 'Dibatalkan';

  @override
  String get jobStatusExpired => 'Kedaluwarsa';

  @override
  String get applyButton => 'Lamar';

  @override
  String get applyWithdraw => 'Batalkan lamaran';

  @override
  String get cvTitle => 'CV kamu';

  @override
  String cvSummary(String district, String skills) {
    return 'Berdomisili di $district. Memiliki keahlian di bidang $skills.';
  }

  @override
  String applyAgreeWage(String wage) {
    return 'Dengan mengirim, kamu setuju upah $wage per orang.';
  }

  @override
  String get applySend => 'Kirim lamaran';

  @override
  String get applyConfirmTitle => 'Kirim lamaran?';

  @override
  String applyConfirmBody(String title, String wage) {
    return 'Lamaran untuk $title dikirim dengan upah $wage. Pastikan CV-mu sudah benar.';
  }

  @override
  String applyNeedSummary(int min) {
    return 'Tulis ringkasan diri minimal $min huruf.';
  }

  @override
  String get applyNeedSkill =>
      'Tambahkan minimal satu keahlian sebelum melamar.';

  @override
  String applyAgreeOwnWage(String wage) {
    return 'Upah hasil nego kamu: $wage. Dengan mengirim, kamu setuju upah ini.';
  }

  @override
  String wageChanged(String wage) {
    return 'Upah berubah jadi $wage. Setuju?';
  }

  @override
  String get wageAgree => 'Setuju upah baru';

  @override
  String get wageDecline => 'Tidak setuju';

  @override
  String get wageNeedsAnswer => 'Upah berubah, jawab dulu';

  @override
  String get wageWaiting => 'Menunggu persetujuan upah baru';

  @override
  String get workApplied => 'Lamaranku';

  @override
  String get workPosted => 'Lowonganku';

  @override
  String get workInvites => 'Undangan';

  @override
  String get viewApplicants => 'Lihat pelamar';

  @override
  String get manageJobButton => 'Kelola pekerjaan';

  @override
  String get myReviews => 'Ulasan saya';

  @override
  String ratingLabel(String rating) {
    return 'Rating $rating';
  }

  @override
  String get homeBalance => 'Saldo UpahGo';

  @override
  String get homeDone => 'Pekerjaan selesai';

  @override
  String get workNoApplications => 'Belum ada lamaran. Cari kerja di Beranda.';

  @override
  String get workNoJobs => 'Belum ada lowongan. Tekan Posting di Beranda.';

  @override
  String get workFilterEmpty => 'Tidak ada yang cocok dengan filter ini.';

  @override
  String get filterAll => 'Semua';

  @override
  String get filterInProcess => 'Diproses';

  @override
  String get filterRunning => 'Berjalan';

  @override
  String get filterDone => 'Selesai';

  @override
  String get filterClosed => 'Ditolak/Batal';

  @override
  String get filterAwaitingPayment => 'Menunggu bayar';

  @override
  String workersNeeded(int count) {
    return 'Butuh $count pekerja';
  }

  @override
  String get stageAccepted => 'Diterima, menunggu pembayaran';

  @override
  String get stageWorking => 'Upah aman, siap bekerja';

  @override
  String get stagePaidOut => 'Selesai, upah masuk saldo';

  @override
  String get applicantsTitle => 'Pelamar';

  @override
  String get manageJobTitle => 'Kelola pekerjaan';

  @override
  String get manageWageSafe =>
      'Upah sudah dibayar dan disimpan aman oleh UpahGo. Upah baru dikirim ke pekerja setelah pekerjaan selesai.';

  @override
  String applicantsCount(int count) {
    return '$count orang';
  }

  @override
  String jobSlotsFilled(int filled, int total) {
    return '$filled dari $total pekerja diterima';
  }

  @override
  String get appNew => 'Baru';

  @override
  String applicantAcceptTitle(String name) {
    return 'Terima $name?';
  }

  @override
  String applicantAcceptBody(String name, String wage) {
    return '$name akan bekerja di lowongan ini dengan upah $wage.';
  }

  @override
  String applicantRejectTitle(String name) {
    return 'Tolak $name?';
  }

  @override
  String applicantRejectBody(String name) {
    return 'Lamaran $name ditolak dan tidak bisa diterima lagi.';
  }

  @override
  String noShowNotYet(String time) {
    return 'Pekerja tidak hadir baru bisa dilaporkan setelah jam mulai kerja ($time).';
  }

  @override
  String get applicantsEmpty => 'Belum ada pelamar.';

  @override
  String get applicantAccept => 'Terima';

  @override
  String get applicantReject => 'Tolak';

  @override
  String get orderRecommended => 'Paling cocok';

  @override
  String get orderNearest => 'Terdekat';

  @override
  String get orderRating => 'Rating';

  @override
  String reasonMonths(int months) {
    return '$months bulan pengalaman';
  }

  @override
  String reasonCompleted(int count) {
    return '$count kerja selesai';
  }

  @override
  String get chatEmpty => 'Belum ada chat.';

  @override
  String get chatFilterAll => 'Semua';

  @override
  String get chatFilterUnread => 'Belum dibaca';

  @override
  String get chatNoUnread => 'Semua chat sudah dibaca.';

  @override
  String get chatUnreadLabel => 'Ada pesan baru';

  @override
  String get chatSafety => 'Jangan transfer uang di luar aplikasi.';

  @override
  String get offerButton => 'Nego upah';

  @override
  String get offerPending => 'Menunggu jawaban';

  @override
  String get offerAccepted => 'Diterima';

  @override
  String get offerRejected => 'Ditolak';

  @override
  String get offerClosed => 'Nego ditutup, lowongan sudah penuh';

  @override
  String get offerAcceptHint =>
      'Upah baru hanya berlaku untuk pelamar ini. Pelamar lain tetap dengan upah awal.';

  @override
  String get chatOffPlatformWarning =>
      'Hati-hati: jangan bayar atau pindah chat di luar UpahGo. Upah aman hanya lewat aplikasi.';

  @override
  String get profileStatusVerified => 'Akun terverifikasi';

  @override
  String get profileStatusPending => 'Data KTP sedang dicek';

  @override
  String get profileStatusRejected => 'Verifikasi ditolak';

  @override
  String get profileStatusUnverified => 'Akun belum terverifikasi';

  @override
  String get profileNoReviews => 'Belum ada ulasan';

  @override
  String profileRating(String rating, int count) {
    return 'Rating $rating ($count ulasan)';
  }

  @override
  String profileJobsCompleted(int count) {
    return '$count pekerjaan selesai';
  }

  @override
  String profileGreenContributor(int count) {
    return 'Kontributor Hijau • $count pekerjaan';
  }

  @override
  String get profileGreenInterest => 'Minat pekerjaan Hijau';

  @override
  String get profileGreenInterestHint =>
      'Lowongan Hijau tampil lebih atas di Untukmu.';

  @override
  String get profileStatsFailed => 'Data profil belum termuat.';

  @override
  String get profileSaveFailed =>
      'Belum tersimpan. Cek internet, lalu coba lagi.';

  @override
  String get editTitle => 'Ubah lowongan';

  @override
  String get editSave => 'Simpan perubahan';

  @override
  String get editDoneTitle => 'Perubahan tersimpan';

  @override
  String get editDoneBody => 'Lowongan sudah diperbarui.';

  @override
  String get editNotEditable =>
      'Lowongan ini tidak bisa diubah lagi karena sudah menunggu pembayaran atau ditutup.';

  @override
  String get editWorkersBelowAccepted =>
      'Jumlah pekerja tidak boleh kurang dari pekerja yang sudah diterima.';

  @override
  String get editWageHint =>
      'Kalau upah diubah, pelamar perlu setuju lagi dengan upah baru.';

  @override
  String get trustCancel => 'Batal';

  @override
  String get crewTitle => 'Pekerja';

  @override
  String get completeHint =>
      'Tekan Pekerjaan Selesai setelah pekerja selesai, sebaiknya di lokasi kerja.';

  @override
  String get completeButton => 'Pekerjaan Selesai';

  @override
  String get completeAllButton => 'Semua pekerjaan selesai';

  @override
  String get completeConfirmTitle => 'Pekerjaan sudah selesai?';

  @override
  String get completeConfirmBody =>
      'Upah langsung masuk ke saldo pekerja dan tidak bisa dibatalkan.';

  @override
  String get workStatusWaiting => 'Menunggu pembayaran';

  @override
  String get workStatusWorking => 'Sedang bekerja';

  @override
  String get workStatusClaimed => 'Klaim tidak hadir sedang diproses';

  @override
  String get workStatusReleased => 'Selesai, upah sudah masuk saldo';

  @override
  String get workStatusRefunded => 'Upah dikembalikan';

  @override
  String get reviewButton => 'Beri ulasan';

  @override
  String get reviewEmployerButton => 'Ulas pemberi kerja';

  @override
  String get reviewDone => 'Ulasan sudah dikirim';

  @override
  String get reviewComment => 'Komentar (boleh kosong)';

  @override
  String get reviewVisibility =>
      'Ulasan tampil setelah kalian berdua mengulas, atau setelah 7 hari.';

  @override
  String get reviewSend => 'Kirim ulasan';

  @override
  String get reportJob => 'Laporkan lowongan';

  @override
  String get reportUser => 'Laporkan pengguna';

  @override
  String get reportTitle => 'Laporkan';

  @override
  String get reportPickCategory => 'Pilih masalahnya:';

  @override
  String get reportFraud => 'Penipuan';

  @override
  String get reportMoneyRequest => 'Minta uang';

  @override
  String get reportHarassment => 'Pelecehan';

  @override
  String get reportIllegalWork => 'Pekerjaan ilegal';

  @override
  String get reportChildLabor => 'Pekerja anak';

  @override
  String get reportFakeIdentity => 'Identitas palsu';

  @override
  String get reportWageMismatch => 'Upah tidak sesuai';

  @override
  String get reportWageNotReleased => 'Upah tidak dicairkan';

  @override
  String get reportGreenMislabel => 'Salah label Hijau';

  @override
  String get reportOther => 'Lainnya';

  @override
  String get reportDescription => 'Ceritakan yang terjadi (boleh kosong)';

  @override
  String get reportAddPhoto => 'Tambah foto bukti';

  @override
  String get reportPhoto => 'Foto';

  @override
  String get reportSend => 'Kirim laporan';

  @override
  String get reportSent => 'Laporan terkirim. Admin akan meninjau.';

  @override
  String get errAlreadyReviewed => 'Kamu sudah memberi ulasan.';

  @override
  String get errPaymentNotPaid =>
      'Upah belum dibayar, jadi belum bisa diselesaikan.';

  @override
  String get errNotReleasable => 'Pekerjaan ini belum bisa diselesaikan.';

  @override
  String reviewDialogTitle(String name) {
    return 'Ulas $name';
  }

  @override
  String reviewStars(int count) {
    return '$count bintang';
  }

  @override
  String get cancelJobButton => 'Batalkan lowongan';

  @override
  String get cancelJobConfirmTitle => 'Batalkan lowongan ini?';

  @override
  String get cancelJobConfirmBody =>
      'Lowongan ditutup dan pelamar tidak bisa melamar lagi. Lowongan yang sudah dibayar tidak bisa dibatalkan.';

  @override
  String get noShowButton => 'Pekerja tidak hadir';

  @override
  String get noShowConfirmBody =>
      'Upah pekerja ini ditahan dulu. Pekerja punya 24 jam untuk membantah. Kalau tidak dibantah, upahnya kembali ke saldo kamu.';

  @override
  String get noShowRebutted =>
      'Bantahanmu sudah terkirim. Admin akan memutuskan.';

  @override
  String get noShowClosed => 'Klaim tidak hadir sudah diputuskan.';

  @override
  String get noShowRebutButton => 'Bantah klaim';

  @override
  String get noShowRebutHint =>
      'Ceritakan bahwa kamu hadir, misalnya jam datang';

  @override
  String get noShowRebutSend => 'Kirim bantahan';

  @override
  String get walletTitle => 'Saldo UpahGo';

  @override
  String get walletBalance => 'Saldo';

  @override
  String get walletWithdraw => 'Tarik saldo';

  @override
  String get walletHistory => 'Riwayat';

  @override
  String get walletHistoryTitle => 'Riwayat transaksi';

  @override
  String get walletBalanceFailed => 'Saldo belum termuat.';

  @override
  String get walletEmpty => 'Belum ada transaksi.';

  @override
  String get walletHistoryFailed => 'Riwayat belum termuat.';

  @override
  String get walletWage => 'Upah masuk';

  @override
  String get walletRefund => 'Uang kembali';

  @override
  String get walletPayout => 'Penarikan';

  @override
  String get walletPayoutReversal => 'Penarikan dibatalkan';

  @override
  String get walletBank => 'Bank';

  @override
  String get walletEwallet => 'Dompet digital';

  @override
  String get walletAmount => 'Jumlah';

  @override
  String get walletAccountBank => 'Nomor rekening';

  @override
  String get walletAccountEwallet => 'Nomor dompet digital';

  @override
  String get walletName => 'Nama pemilik';

  @override
  String get walletNameHint => 'Harus sama dengan nama di KTP.';

  @override
  String get walletSimulated => 'Versi uji coba: penarikan masih simulasi.';

  @override
  String get walletNameMismatch =>
      'Nama pemilik harus sama dengan nama di KTP.';

  @override
  String get walletInsufficient => 'Saldo tidak cukup.';

  @override
  String get profileJobTypes => 'Jenis kerja yang dicari';

  @override
  String get myDataTitle => 'Data saya';

  @override
  String get myDataIntro =>
      'Ini data kamu yang disimpan UpahGo. Kamu bisa mengubahnya atau menghapus akun.';

  @override
  String get myDataEmpty => 'Belum diisi';

  @override
  String get myDataName => 'Nama';

  @override
  String get myDataDistrict => 'Domisili';

  @override
  String get myDataAbout => 'Tentang saya';

  @override
  String get myDataEducation => 'Pendidikan';

  @override
  String get myDataSkills => 'Keahlian';

  @override
  String get myDataExperiences => 'Pengalaman';

  @override
  String get myDataCertifications => 'Sertifikat';

  @override
  String get myDataKtp => 'KTP';

  @override
  String get myDataKtpValue =>
      'NIK disimpan sebagai kode acak. Foto KTP dan selfie dihapus setelah verifikasi selesai.';

  @override
  String get deleteTitle => 'Hapus akun';

  @override
  String get deleteExplain =>
      'Data pribadimu dihapus dan kamu tidak bisa masuk lagi. Riwayat transaksi tetap disimpan tanpa namamu.';

  @override
  String get deleteButton => 'Hapus akun';

  @override
  String get deleteConfirmTitle => 'Yakin hapus akun?';

  @override
  String get deleteConfirmBody => 'Ini tidak bisa dibatalkan.';

  @override
  String get deleteBlockedBalance =>
      'Tarik dulu semua saldo sebelum menghapus akun.';

  @override
  String get deleteBlockedWork =>
      'Selesaikan dulu pekerjaan yang sedang berjalan.';

  @override
  String get errNotClaimable => 'Klaim belum bisa diajukan untuk pekerja ini.';

  @override
  String get errRebuttalClosed => 'Waktu membantah sudah habis.';

  @override
  String get errNotCancellable =>
      'Lowongan yang sudah dibayar tidak bisa dibatalkan.';

  @override
  String noShowConfirmTitle(String name) {
    return '$name tidak hadir?';
  }

  @override
  String noShowWorkerNotice(String date, String time) {
    return 'Pemberi kerja bilang kamu tidak hadir. Kalau kamu hadir, bantah sebelum $date jam $time. Kalau tidak, upah kembali ke pemberi kerja.';
  }

  @override
  String noShowPhotos(int count) {
    return '$count foto bukti';
  }

  @override
  String walletMinimum(String amount) {
    return 'Minimal penarikan $amount.';
  }

  @override
  String walletAmountHint(String min, String max) {
    return 'Minimal $min, maksimal $max';
  }

  @override
  String get consentDetail =>
      'Foto KTP dan selfie dipakai hanya untuk cek identitas dan umur 18+. NIK disimpan sebagai kode acak, dan foto dihapus setelah verifikasi selesai. Data profilmu dipakai untuk mencocokkan pekerjaan. Kamu bisa melihat, mengubah, atau menghapus datamu kapan saja di menu Data saya.';

  @override
  String get consentAgree => 'Saya setuju data saya diproses seperti di atas.';

  @override
  String get reviewsShow => 'Lihat ulasan';

  @override
  String get walletPayment => 'Bayar upah';

  @override
  String reviewsOf(String name) {
    return 'Ulasan untuk $name';
  }

  @override
  String get payTitle => 'Bayar upah';

  @override
  String get payButton => 'Bayar upah';

  @override
  String get payNeeded =>
      'Semua pekerja sudah diterima. Bayar upah supaya pekerjaan bisa dimulai.';

  @override
  String get payTotal => 'Total upah';

  @override
  String get payChooseMethod => 'Pilih cara bayar';

  @override
  String get payOpenFailed =>
      'Aplikasi pembayaran belum bisa dibuka. Pilih cara bayar lain.';

  @override
  String get payClosePage => 'Tutup halaman bayar';

  @override
  String get payHow =>
      'Pilih cara bayar: QRIS, dompet digital, transfer bank, atau minimarket.';

  @override
  String get payOnce =>
      'Link bayar hanya berlaku sekali. Kalau waktunya habis, lowongan dibatalkan.';

  @override
  String get payDoneButton => 'Kelola pekerjaan';

  @override
  String get payPaidTitle => 'Pembayaran berhasil';

  @override
  String get payPaidBody =>
      'Upah disimpan aman sampai pekerjaan selesai. Pekerja sudah diberi tahu.';

  @override
  String get payExpiredTitle => 'Waktu bayar habis';

  @override
  String get payExpiredBody =>
      'Upah tidak dibayar dalam 60 menit, jadi lowongan dibatalkan dan pekerja diberi tahu.';

  @override
  String get payWageSafe =>
      'Upah sudah dibayar dan disimpan aman. Kamu bisa mulai bekerja.';

  @override
  String get notifTitle => 'Notifikasi';

  @override
  String get notifEmpty => 'Belum ada notifikasi.';

  @override
  String get notifChatMessage => 'Ada pesan baru.';

  @override
  String get notifOfferAccepted => 'Tawaran upahmu diterima.';

  @override
  String get notifOfferRejected => 'Tawaran upahmu ditolak.';

  @override
  String get notifReviewReceived => 'Kamu mendapat ulasan baru.';

  @override
  String get notifReportResolved => 'Laporanmu sudah ditinjau admin.';

  @override
  String get notifVerificationApproved =>
      'KTP kamu sudah diverifikasi. Sekarang kamu bisa melamar dan memasang lowongan.';

  @override
  String get notifVerificationRejected => 'Verifikasi KTP kamu ditolak admin.';

  @override
  String get adminTitle => 'Admin';

  @override
  String get adminTabVerify => 'Verifikasi';

  @override
  String get adminTabJobs => 'Lowongan';

  @override
  String get adminTabReports => 'Laporan';

  @override
  String get adminTabClaims => 'Sengketa';

  @override
  String get adminTabMetrics => 'Metrik';

  @override
  String get adminTabDashboard => 'Dashboard';

  @override
  String get adminTabUsers => 'Pengguna';

  @override
  String get adminNeedsAction => 'Perlu ditindak';

  @override
  String get adminOverview => 'Ringkasan';

  @override
  String get adminMetricUsersTotal => 'Semua pengguna';

  @override
  String get adminMetricSuspended => 'Akun ditangguhkan';

  @override
  String get adminMetricOpen => 'Lowongan dibuka';

  @override
  String get adminMetricWageTotal => 'Upah dibayar lewat UpahGo';

  @override
  String get adminSearchUsers => 'Cari nama atau kecamatan';

  @override
  String adminUserLine(int posted, int applied, int done) {
    return '$posted lowongan • $applied lamaran • $done selesai';
  }

  @override
  String get adminStatusSuspended => 'Ditangguhkan';

  @override
  String get adminStatusPending => 'Perlu ditinjau';

  @override
  String get adminStatusUnverified => 'Belum verifikasi';

  @override
  String get adminActivate => 'Aktifkan';

  @override
  String adminSuspendTitle(String name) {
    return 'Tangguhkan $name?';
  }

  @override
  String get adminSuspendBody =>
      'Akun ini tidak bisa posting, melamar, atau chat sampai diaktifkan lagi.';

  @override
  String adminActivateTitle(String name) {
    return 'Aktifkan $name?';
  }

  @override
  String get adminActivateBody => 'Akun ini bisa dipakai lagi seperti biasa.';

  @override
  String get adminEmpty => 'Tidak ada yang perlu ditinjau.';

  @override
  String get adminKtpPhoto => 'Foto KTP';

  @override
  String get adminSelfie => 'Selfie';

  @override
  String get adminApprove => 'Setujui';

  @override
  String get adminReject => 'Tolak';

  @override
  String get adminActionNone => 'Abaikan';

  @override
  String get adminActionWarning => 'Peringatan';

  @override
  String get adminActionHide => 'Sembunyikan';

  @override
  String get adminActionSuspend => 'Tangguhkan';

  @override
  String get adminActionBan => 'Blokir';

  @override
  String get adminClaimForWorker => 'Pekerja hadir (upah cair)';

  @override
  String get adminClaimForEmployer => 'Pekerja tidak hadir (upah kembali)';

  @override
  String get adminMetricUsers => 'Pengguna terverifikasi';

  @override
  String get adminMetricPosted => 'Lowongan diposting';

  @override
  String get adminMetricFilled => 'Lowongan terisi';

  @override
  String get adminMetricGreenFilled => 'Lowongan Hijau terisi';

  @override
  String get adminMetricGreenWorkers => 'Pekerja pernah kerja Hijau';

  @override
  String get adminMetricPaid => 'Pembayaran berhasil';

  @override
  String get adminMetricExpired => 'QRIS kedaluwarsa';

  @override
  String get adminMetricClaims => 'Klaim tidak hadir';

  @override
  String get adminMetricReports => 'Laporan masuk';

  @override
  String get adminMetricReports48h => 'Laporan selesai dalam 48 jam';

  @override
  String get adminMetricRating => 'Rating rata-rata';

  @override
  String get errApplyRestricted =>
      'Kamu sementara tidak bisa melamar karena beberapa kali tidak hadir.';

  @override
  String get errNotAdmin => 'Hanya admin yang bisa melakukan ini.';

  @override
  String get errNotAwaitingPayment =>
      'Lowongan ini belum atau tidak lagi menunggu pembayaran.';

  @override
  String payCountdown(String time) {
    return 'Sisa waktu $time';
  }

  @override
  String notifApplicationNew(String title) {
    return 'Pelamar baru di $title.';
  }

  @override
  String notifApplicationAccepted(String title) {
    return 'Kamu diterima di $title.';
  }

  @override
  String notifApplicationRejected(String title) {
    return 'Lamaranmu di $title belum diterima.';
  }

  @override
  String notifWageOffer(String amount) {
    return 'Ada tawaran upah $amount.';
  }

  @override
  String notifQrisReady(String title) {
    return 'Slot $title sudah penuh. Bayar upah lewat QRIS.';
  }

  @override
  String notifPaymentPaid(String title) {
    return 'Upah $title sudah dibayar dan aman.';
  }

  @override
  String notifJobCancelled(String title) {
    return 'Lowongan $title dibatalkan.';
  }

  @override
  String notifWorkDone(String title) {
    return 'Pekerjaan $title selesai. Jangan lupa beri ulasan.';
  }

  @override
  String notifWageReleased(String amount, String title) {
    return 'Upah $amount dari $title masuk saldo.';
  }

  @override
  String notifWageRefunded(String amount, String title) {
    return 'Uang $amount dari $title kembali ke saldo.';
  }

  @override
  String notifNoShowClaimed(String title) {
    return 'Pemberi kerja $title bilang kamu tidak hadir. Bantah dalam 24 jam kalau kamu hadir.';
  }

  @override
  String notifReminder(String title, int hours) {
    return 'Tekan Pekerjaan Selesai untuk $title. Upah otomatis cair dalam $hours jam.';
  }

  @override
  String adminBirthDate(String date) {
    return 'Lahir $date';
  }

  @override
  String adminReportLine(String reporter, String target) {
    return '$reporter melaporkan $target';
  }

  @override
  String adminClaimLine(String employer, String worker) {
    return '$employer bilang $worker tidak hadir';
  }

  @override
  String get mapTitle => 'Pilih titik kerja';

  @override
  String get mapHint => 'Ketuk peta di lokasi kerja.';

  @override
  String get mapUse => 'Pakai titik ini';

  @override
  String get mapPick => 'Pilih di peta';

  @override
  String get mapUseCurrent => 'Pilih lokasi saat ini';

  @override
  String get mapAttribution => '© OpenStreetMap contributors';

  @override
  String chatWaiting(String text) {
    return 'Menunggu sinyal: \"$text\"';
  }

  @override
  String get inviteTitle => 'Undangan kerja';

  @override
  String get inviteIntro =>
      'Pemberi kerja mencari pekerja yang cocok denganmu. Kamu hanya ikut kalau menekan Terima.';

  @override
  String get inviteEmpty => 'Belum ada undangan.';

  @override
  String get inviteAccept => 'Terima';

  @override
  String get inviteNegotiate => 'Nego upah';

  @override
  String get inviteReject => 'Tolak';

  @override
  String inviteRejectTitle(String title) {
    return 'Tolak undangan $title?';
  }

  @override
  String get inviteRejectBody =>
      'Undangan ini akan hilang dari daftar dan tidak bisa dibuka lagi.';

  @override
  String get inviteAcceptedMoved =>
      'Undangan diterima. Pekerjaan ini sekarang ada di Lamaranku.';

  @override
  String get inviteDetail => 'Lihat detail';

  @override
  String get inviteStatusSent => 'Terkirim';

  @override
  String get inviteStatusSeen => 'Dilihat';

  @override
  String get inviteStatusAccepted => 'Diterima';

  @override
  String get inviteStatusRejected => 'Ditolak';

  @override
  String get inviteSectionTitle => 'Cari pekerja otomatis';

  @override
  String get inviteSectionIntro =>
      'UpahGo mengundang pekerja yang paling cocok dan dekat, bertahap sampai slot penuh.';

  @override
  String get inviteSectionOn => 'Undangan sedang dikirim bertahap.';

  @override
  String get inviteStart => 'Cari pekerja otomatis';

  @override
  String get inviteNoneYet =>
      'Belum ada pekerja yang cocok. Undangan berikutnya dikirim otomatis.';

  @override
  String get inviteAcceptSetting => 'Terima undangan kerja otomatis';

  @override
  String get inviteAcceptSettingHint =>
      'Pemberi kerja bisa mengundangmu ke lowongan yang cocok.';

  @override
  String get postSubmitAndFind => 'Posting dan cari pekerja';

  @override
  String get wageBelow => 'Di bawah kisaran';

  @override
  String get wageFair => 'Wajar';

  @override
  String get wageAbove => 'Di atas kisaran';

  @override
  String get cvAiButton => 'Rapikan dengan AI';

  @override
  String get cvAiWorking => 'AI sedang menyusun…';

  @override
  String get cvAiLabel =>
      'Disusun AI dari datamu. Periksa dan ubah kalau ada yang kurang pas.';

  @override
  String get cvAiUnavailable =>
      'AI sedang tidak tersedia. CV biasa tetap bisa dikirim.';

  @override
  String get cvAiConsentTitle => 'Boleh datamu diproses AI?';

  @override
  String get cvAiConsentBody =>
      'Data profilmu dikirim ke layanan AI untuk menyusun teks. AI hanya memakai data yang kamu isi.';

  @override
  String get portfolioTitle => 'Portofolio';

  @override
  String get portfolioVerified => 'Terverifikasi UpahGo';

  @override
  String get portfolioVerifiedNote =>
      'Pekerjaan ini selesai lewat UpahGo, jadi isinya tidak bisa diubah. Kamu tetap bisa menambah foto.';

  @override
  String get portfolioPdfFooter => 'Dibuat dengan UpahGo';

  @override
  String get portfolioPdfFailed => 'PDF belum berhasil dibuat. Coba lagi.';

  @override
  String get cvPdfButton => 'Unduh CV (PDF)';

  @override
  String get cvViewButton => 'Lihat CV';

  @override
  String get cvPortfolioTitle => 'Foto hasil kerja';

  @override
  String get cvDownload => 'Unduh PDF';

  @override
  String get cvAtsAbout => 'Ringkasan Profil';

  @override
  String get cvAtsSkills => 'Keahlian';

  @override
  String get cvAtsExperience => 'Pengalaman Kerja';

  @override
  String get cvAtsEducation => 'Pendidikan Terakhir';

  @override
  String get cvAtsCertifications => 'Sertifikasi';

  @override
  String get adminNotAdmin =>
      'Akun ini bukan akun admin. Masuk dengan nomor admin.';

  @override
  String get portfolioView => 'Lihat';

  @override
  String get portfolioPickHint =>
      'Centang proyek yang mau dimasukkan ke portofolio, lalu lihat atau unduh PDF-nya.';

  @override
  String portfolioPick(String title) {
    return 'Masukkan $title ke PDF';
  }

  @override
  String get portfolioAdd => 'Tambah proyek';

  @override
  String get portfolioEmpty =>
      'Belum ada proyek. Tambahkan pekerjaan yang pernah kamu lakukan.';

  @override
  String get portfolioMaking => 'Membuat PDF…';

  @override
  String get portfolioAiUnavailable =>
      'AI sedang tidak tersedia. Isi kolom di bawah secara manual.';

  @override
  String get portfolioPhotoWarnTitle => 'Sebelum menambah foto';

  @override
  String get portfolioPhotoWarnBody =>
      'Jangan pakai foto yang menampilkan wajah orang lain, KTP, alamat, atau data pribadi lain.';

  @override
  String get portfolioDelete => 'Hapus proyek';

  @override
  String get portfolioStory =>
      'Ceritakan pekerjaan ini, lalu biarkan AI mengisi kolomnya. Atau isi langsung.';

  @override
  String get portfolioAiButton => 'Isi dengan AI';

  @override
  String get portfolioFieldTitle => 'Judul proyek';

  @override
  String get portfolioFieldMonths => 'Lama kerja (bulan)';

  @override
  String get portfolioAddPhotos => 'Tambah foto';

  @override
  String get portfolioFaceChecking => 'Memeriksa foto…';

  @override
  String get portfolioFaceWarnTitle => 'Foto ini menampilkan wajah';

  @override
  String portfolioFaceWarnBody(int count) {
    return 'Ada wajah di $count foto. Pastikan itu wajahmu, bukan orang lain. Jangan unggah foto KTP, alamat, atau data pribadi.';
  }

  @override
  String get portfolioFaceKeep => 'Pakai tetap';

  @override
  String get portfolioFaceRemove => 'Buang foto';

  @override
  String get portfolioSave => 'Simpan proyek';

  @override
  String inviteAcceptTitle(String title) {
    return 'Terima undangan $title?';
  }

  @override
  String inviteAcceptBody(String amount) {
    return 'Kamu langsung masuk ke lowongan ini dengan upah $amount per orang.';
  }

  @override
  String inviteWave(int wave) {
    return 'Gelombang $wave';
  }

  @override
  String wageRangeHint(String low, String high, String median, int count) {
    return 'Kisaran wajar per hari di sini $low–$high (median $median), dari $count pekerjaan selesai.';
  }

  @override
  String wageBasis(String low, String high, int count) {
    return 'Kisaran per hari $low–$high, dari $count pekerjaan selesai di wilayah ini.';
  }

  @override
  String portfolioPhotos(int count) {
    return '$count foto';
  }

  @override
  String portfolioMakePdf(int count) {
    return 'Unduh PDF ($count)';
  }

  @override
  String portfolioRole(String role) {
    return 'Peran: $role.';
  }

  @override
  String notifInvitation(String title, String amount) {
    return 'Kamu diundang ke $title ($amount).';
  }

  @override
  String notifJobMatch(String title) {
    return 'Lowongan baru yang sangat cocok: $title.';
  }

  @override
  String get selfieStepLook => 'Langkah 1 dari 2: tatap kamera, mata terbuka.';

  @override
  String get selfieStepSmile => 'Langkah 2 dari 2: foto lagi sambil tersenyum.';

  @override
  String get selfieTakeLook => 'Foto wajah';

  @override
  String get selfieTakeSmile => 'Foto sambil senyum & kirim';

  @override
  String get selfieRestart => 'Ulangi dari awal';

  @override
  String get selfieNoFace =>
      'Wajah tidak terlihat. Cari tempat terang, lalu coba lagi.';

  @override
  String get selfieManyFaces =>
      'Ada lebih dari satu wajah. Foto sendirian saja.';

  @override
  String get selfieEyesClosed =>
      'Mata terlihat tertutup. Buka mata, lalu coba lagi.';

  @override
  String get selfieNoSmile =>
      'Senyum belum terlihat. Coba lagi sambil tersenyum lebar.';

  @override
  String get selfieCheckFailed => 'Wajah belum bisa diperiksa. Coba lagi.';

  @override
  String get ktpNoFace =>
      'Foto wajah di KTP tidak terlihat. Foto ulang KTP-mu.';

  @override
  String get ktpRetake => 'Foto ulang KTP';

  @override
  String get voiceRecord => 'Kirim pesan suara';

  @override
  String get voiceRecording => 'Merekam…';

  @override
  String get voiceMicDenied =>
      'Izin mikrofon ditolak. Aktifkan di pengaturan HP.';

  @override
  String get voiceMessage => 'Pesan suara';

  @override
  String get voicePlay => 'Putar pesan suara';

  @override
  String get voicePause => 'Jeda';

  @override
  String get voiceUnavailable => 'Pesan suara belum bisa diputar. Coba lagi.';

  @override
  String get liveTitle => 'Ngobrol dengan AI';

  @override
  String get liveListening => 'Mendengarkan…';

  @override
  String get liveAiSpeaking => 'AI bicara…';

  @override
  String get liveConnecting => 'Menyambungkan…';

  @override
  String get liveDone => 'Selesai';

  @override
  String get liveTypeInstead => 'Ketik saja';

  @override
  String get liveUseHeard => 'Pakai yang sudah terdengar';

  @override
  String get liveNothingHeard => 'Belum ada yang terdengar. Coba bicara lagi.';

  @override
  String get liveUnavailable =>
      'Ngobrol suara sedang tidak bisa. Coba lagi atau ketik saja.';

  @override
  String get liveMicDenied =>
      'Izinkan mikrofon untuk ngobrol, atau ketik saja.';

  @override
  String get liveDailyLimit => 'Batas ngobrol hari ini habis. Ketik saja, ya.';

  @override
  String get liveStart => 'Ngobrol dengan AI';

  @override
  String get liveVoiceConsentBody =>
      'Suaramu dikirim ke Google Gemini supaya AI bisa paham. UpahGo tidak menyimpan rekaman suaramu. Google dapat memakai data ini sesuai ketentuannya.';

  @override
  String liveYouSaid(String text) {
    return 'Kamu: $text';
  }

  @override
  String get fieldWorkMode => 'Cara kerja';

  @override
  String get workModeOnsite => 'Di lokasi';

  @override
  String get workModeOnline => 'Online';

  @override
  String get workModeHybrid => 'Hybrid';

  @override
  String get workModeOnlineNote =>
      'Kerja online: cukup isi kecamatan atau kota.';

  @override
  String get jobPhotoAdd => 'Tambah foto (tidak wajib)';

  @override
  String get jobPhotoChange => 'Ganti foto';

  @override
  String get jobPhotoRemove => 'Hapus foto';

  @override
  String get jobPhotoNote =>
      'Foto tempat atau alat kerja. Jangan foto wajah orang atau nomor rumah.';

  @override
  String get jobPhotoFailed =>
      'Foto belum terkirim. Coba lagi atau hapus fotonya.';

  @override
  String get jobPhotoLabel => 'Foto pekerjaan';

  @override
  String get jobPhotoRemoveOne => 'Hapus foto ini';

  @override
  String jobPhotoCount(int current, int total) {
    return '$current/$total';
  }

  @override
  String get commonBack => 'Kembali';

  @override
  String get jobShare => 'Bagikan';

  @override
  String jobShareText(String title, String wage, String place, String dates) {
    return 'Lowongan di UpahGo: $title\nUpah $wage\n$place · $dates\nCari \"$title\" di aplikasi UpahGo.';
  }

  @override
  String get brandName => 'UpahGo';

  @override
  String get homeSearchHint => 'Cari Pekerjaan';

  @override
  String get matchExperienceTag => 'Sesuai pengalamanmu';

  @override
  String get matchSkillTag => 'Sesuai keahlianmu';

  @override
  String get jobMore => 'Lainnya';

  @override
  String get reportThisJob => 'Laporkan lowongan ini';

  @override
  String get helpNeed => 'Butuh bantuan?';

  @override
  String get helpTitle => 'Bantuan';

  @override
  String get helpNoFee =>
      'Lowongan asli tidak pernah minta uang dari pelamar. Kalau diminta bayar, laporkan.';

  @override
  String get helpChat =>
      'Bicara dengan pemberi kerja lewat Chat di aplikasi. Nomor HP tidak pernah dibagikan.';

  @override
  String get helpWage =>
      'Upah dibayar ke UpahGo dulu, lalu dicairkan ke kamu setelah kerja selesai.';

  @override
  String get posterViewProfile => 'Lihat profil';

  @override
  String get posterRatingLabel => 'Penilaian';

  @override
  String get posterJobsLabel => 'Pekerjaan diposting';

  @override
  String get posterReviews => 'Ulasan';

  @override
  String posterProfileTitle(String name) {
    return 'Profil $name';
  }

  @override
  String get activeNow => 'Aktif baru saja';

  @override
  String get posterNoRating => '-';

  @override
  String activeMinutes(int n) {
    return 'Aktif $n menit yang lalu';
  }

  @override
  String activeHours(int n) {
    return 'Aktif $n jam yang lalu';
  }

  @override
  String activeDays(int n) {
    return 'Aktif $n hari yang lalu';
  }

  @override
  String posterRating(String rating) {
    return '$rating/5';
  }

  @override
  String get suggestTitle => 'Pekerja paling cocok';

  @override
  String get suggestIntro =>
      'Diurutkan dari CV dan portofolio yang paling sesuai. Undangan dikirim otomatis ke yang teratas. Pekerja tetap memilih Terima atau Tolak.';

  @override
  String get suggestEmpty =>
      'Belum ada pekerja yang cocok di sekitar lokasi. UpahGo terus mencari dan mengundang otomatis.';

  @override
  String get suggestInvite => 'Undang';

  @override
  String get suggestInvited => 'Diundang';

  @override
  String get suggestHeld =>
      'Lowongan sedang dicek admin. Undangan dikirim setelah disetujui.';

  @override
  String get suggestDone => 'Selesai';

  @override
  String suggestScore(int score) {
    return 'Skor $score';
  }

  @override
  String suggestExperience(String titles) {
    return 'Pengalaman: $titles';
  }

  @override
  String get errInviteLimit =>
      'Pekerja ini sudah menerima banyak undangan hari ini.';

  @override
  String get portfolioFieldStart => 'Mulai';

  @override
  String get portfolioFieldEnd => 'Selesai';

  @override
  String get portfolioPickMonth => 'Pilih bulan';

  @override
  String get portfolioPresent => 'sekarang';

  @override
  String get portfolioDatesWrong =>
      'Bulan selesai tidak boleh sebelum bulan mulai.';

  @override
  String get portfolioClearDate => 'Hapus tanggal';

  @override
  String get portfolioPdfExperiences => 'Pengalaman kerja';

  @override
  String get portfolioPdfAbout => 'Tentang saya';

  @override
  String portfolioPdfRating(String rating, int count) {
    return 'Rating $rating dari $count ulasan';
  }

  @override
  String portfolioPdfDone(int count) {
    return '$count pekerjaan selesai di UpahGo';
  }

  @override
  String get filterCategory => 'Kategori';

  @override
  String get filterAllCategories => 'Semua kategori';

  @override
  String get greenJobLabel => 'Pekerjaan Hijau';

  @override
  String get filterJobType => 'Jenis';

  @override
  String get filterAllJobTypes => 'Semua jenis';

  @override
  String radiusShort(int km) {
    return '$km km';
  }

  @override
  String homeJobCount(int count) {
    return '$count lowongan';
  }

  @override
  String get homeFitFirst => 'Yang cocok dengan profilmu ada paling atas';

  @override
  String get workFilterTooltip => 'Saring menurut status';

  @override
  String get workNewApplicantsDot => 'Ada pelamar baru';

  @override
  String workInvitesWaiting(int count) {
    return 'Undangan, $count menunggu jawaban';
  }

  @override
  String workNewApplicants(int count) {
    return '$count pelamar baru';
  }

  @override
  String get profileSectionAccount => 'Akun';

  @override
  String get profileSectionWork => 'Preferensi kerja';

  @override
  String get profileSectionOther => 'Lainnya';

  @override
  String get myDataHint => 'Lihat dan ubah profilmu';

  @override
  String portfolioUse(int count) {
    return 'Lihat / Unduh ($count)';
  }

  @override
  String get portfolioViewHint => 'Buka portofolio di aplikasi';

  @override
  String get portfolioDownloadHint => 'Simpan ke HP atau kirim lewat WhatsApp';

  @override
  String get suggestAllInvited =>
      'Semua pekerja yang cocok sudah diundang. Yang menerima akan muncul di daftar pelamar.';

  @override
  String suggestSent(String name) {
    return 'Undangan terkirim ke $name';
  }

  @override
  String inviteSentCount(int count) {
    return 'Undangan sudah terkirim. $count pekerja belum menjawab.';
  }

  @override
  String get chatRoleEmployer => 'Lowonganmu';

  @override
  String get chatRoleWorker => 'Lamaranmu';

  @override
  String chatPickJob(String name) {
    return 'Chat dengan $name';
  }

  @override
  String chatJobsCount(int count) {
    return '$count pekerjaan, ketuk untuk memilih';
  }

  @override
  String get withdrawConfirmTitle => 'Batalkan lamaran?';

  @override
  String withdrawConfirmBody(String job) {
    return 'Lamaranmu untuk \"$job\" akan dibatalkan dan pemberi kerja tidak bisa memilihmu lagi.';
  }

  @override
  String get withdrawKeep => 'Tidak jadi';

  @override
  String applicantsSlots(int count, int filled, int total) {
    return '$count pelamar · $filled/$total diterima';
  }

  @override
  String get orderTooltip => 'Urutkan pelamar';

  @override
  String payTotalButton(String amount) {
    return 'Bayar $amount';
  }

  @override
  String get cvAiShort => 'Rapikan AI';

  @override
  String get cvSummaryHint => 'Ceritakan singkat tentang dirimu';

  @override
  String get cvEducationSection => 'Pendidikan & sertifikat';

  @override
  String cvForJob(String job) {
    return 'Untuk lowongan: $job';
  }

  @override
  String get perWorkerShort => ' /orang';

  @override
  String get homeJobsTitle => 'Lowongan';

  @override
  String get filterAllStatus => 'Semua status';

  @override
  String workAppliedCount(int count) {
    return '$count lamaran';
  }

  @override
  String workPostedCount(int count) {
    return '$count lowongan';
  }

  @override
  String get profileStatRating => 'Rating';

  @override
  String get profileStatReviews => 'Ulasan';

  @override
  String get profileStatDone => 'Selesai';

  @override
  String get walletHistoryShort => 'Riwayat';

  @override
  String reviewHiddenUntil(String date) {
    return 'Belum terlihat orang lain sampai dia menilai balik, paling lambat $date';
  }

  @override
  String reviewsCount(int count) {
    return '$count ulasan';
  }

  @override
  String get reviewsForMe => 'Untukku';

  @override
  String get reviewsByMe => 'Dariku';

  @override
  String get reviewsByMeEmpty => 'Kamu belum menulis ulasan.';

  @override
  String get homeHello => 'Halo!';

  @override
  String homeHelloName(String name) {
    return 'Halo, $name';
  }

  @override
  String get homeGreetingSub => 'Cari kerja dekat rumahmu';

  @override
  String get homePostedShort => 'Lowongan';

  @override
  String get chatNoMessagesYet => 'Belum ada pesan';

  @override
  String get chatVoicePreview => 'Pesan suara';

  @override
  String chatOfferPreview(String amount) {
    return 'Tawaran upah $amount';
  }

  @override
  String chatYou(String text) {
    return 'Kamu: $text';
  }

  @override
  String get myDataAboutSection => 'Tentang aku';

  @override
  String get myDataWorkSection => 'Keahlian dan pengalaman';

  @override
  String get adminTabActivity => 'Aktivitas';

  @override
  String get adminTabAllJobs => 'Semua lowongan';

  @override
  String get adminTabChats => 'Chat';

  @override
  String get adminTabMoney => 'Transaksi';

  @override
  String get adminTabReviews => 'Ulasan';

  @override
  String get adminTabModeration => 'Moderasi';

  @override
  String get adminGroupMonitor => 'Pantau';

  @override
  String get adminGroupAction => 'Tindak lanjut';

  @override
  String get adminSearchJobs => 'Cari judul, pemberi kerja, atau wilayah';

  @override
  String get adminNothingYet => 'Belum ada data.';

  @override
  String adminActUserJoined(String name) {
    return '$name mendaftar';
  }

  @override
  String adminActJobPosted(String name) {
    return '$name memasang lowongan';
  }

  @override
  String adminActApplication(String name) {
    return '$name melamar';
  }

  @override
  String adminActPaymentPaid(String name) {
    return '$name membayar upah';
  }

  @override
  String adminActWorkDone(String name) {
    return '$name menyelesaikan pekerjaan';
  }

  @override
  String adminActReview(String name) {
    return '$name memberi ulasan';
  }

  @override
  String adminActReport(String name) {
    return '$name membuat laporan';
  }

  @override
  String adminActPayout(String name) {
    return '$name menarik saldo';
  }

  @override
  String adminJobPoster(String name) {
    return 'Oleh $name';
  }

  @override
  String adminJobApplicants(int applicants, int accepted, int needed) {
    return '$applicants pelamar, $accepted/$needed diterima';
  }

  @override
  String get adminJobPayment => 'Pembayaran';

  @override
  String get adminJobNoPayment => 'Belum ada pembayaran';

  @override
  String get adminJobApplicantsTitle => 'Pelamar';

  @override
  String get adminJobChatsTitle => 'Chat';

  @override
  String get adminPaymentPending => 'Menunggu';

  @override
  String get adminPaymentPaid => 'Lunas';

  @override
  String get adminPaymentExpired => 'Kedaluwarsa';

  @override
  String get adminPaymentRefunded => 'Dikembalikan';

  @override
  String get adminAppSubmitted => 'Melamar';

  @override
  String get adminAppAccepted => 'Diterima';

  @override
  String get adminAppRejected => 'Ditolak';

  @override
  String get adminAppWithdrawn => 'Dibatalkan';

  @override
  String adminChatBetween(String employer, String worker) {
    return '$employer dan $worker';
  }

  @override
  String adminChatCount(int count) {
    return '$count pesan';
  }

  @override
  String adminChatOffer(String amount) {
    return 'Nego upah $amount';
  }

  @override
  String get adminMoneyPayment => 'Bayar QRIS';

  @override
  String adminReviewFor(String from, String to) {
    return '$from untuk $to';
  }

  @override
  String get adminReviewHidden => 'Belum tampil';
}
