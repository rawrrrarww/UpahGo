import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('id')];

  /// App name. Brand, not translated.
  ///
  /// In id, this message translates to:
  /// **'UpahGo'**
  String get appTitle;

  /// No description provided for @commonRetry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get commonRetry;

  /// No description provided for @commonContinue.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get commonContinue;

  /// No description provided for @commonSignOut.
  ///
  /// In id, this message translates to:
  /// **'Keluar'**
  String get commonSignOut;

  /// TalkBack label for a loading spinner.
  ///
  /// In id, this message translates to:
  /// **'Memuat…'**
  String get commonLoading;

  /// No description provided for @loadingStatusError.
  ///
  /// In id, this message translates to:
  /// **'Data akun belum bisa dimuat.'**
  String get loadingStatusError;

  /// Welcome screen headline under the logo.
  ///
  /// In id, this message translates to:
  /// **'Kerja dekat rumah,\nupah pasti dibayar.'**
  String get welcomeTagline;

  /// No description provided for @welcomePhoneButton.
  ///
  /// In id, this message translates to:
  /// **'Masuk dengan nomor HP'**
  String get welcomePhoneButton;

  /// No description provided for @welcomeGoogleButton.
  ///
  /// In id, this message translates to:
  /// **'Masuk dengan Google'**
  String get welcomeGoogleButton;

  /// Short note under the sign-in buttons (BR-01).
  ///
  /// In id, this message translates to:
  /// **'Khusus 18 tahun ke atas.'**
  String get welcomeAgeNote;

  /// No description provided for @phoneTitle.
  ///
  /// In id, this message translates to:
  /// **'Nomor HP kamu'**
  String get phoneTitle;

  /// No description provided for @phoneFieldLabel.
  ///
  /// In id, this message translates to:
  /// **'Nomor HP'**
  String get phoneFieldLabel;

  /// No description provided for @phoneFieldHint.
  ///
  /// In id, this message translates to:
  /// **'812 3456 7890'**
  String get phoneFieldHint;

  /// No description provided for @phoneInvalid.
  ///
  /// In id, this message translates to:
  /// **'Nomor HP belum benar. Contoh: 0812 3456 7890'**
  String get phoneInvalid;

  /// No description provided for @phoneSendButton.
  ///
  /// In id, this message translates to:
  /// **'Kirim kode'**
  String get phoneSendButton;

  /// No description provided for @phonePrivacyNote.
  ///
  /// In id, this message translates to:
  /// **'Nomor kamu tidak pernah ditampilkan ke orang lain.'**
  String get phonePrivacyNote;

  /// No description provided for @otpTitle.
  ///
  /// In id, this message translates to:
  /// **'Masukkan kode'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In id, this message translates to:
  /// **'Kode 6 angka dikirim ke {phone}'**
  String otpSentTo(String phone);

  /// No description provided for @otpFieldLabel.
  ///
  /// In id, this message translates to:
  /// **'Kode'**
  String get otpFieldLabel;

  /// No description provided for @otpInvalidLength.
  ///
  /// In id, this message translates to:
  /// **'Kode harus 6 angka.'**
  String get otpInvalidLength;

  /// No description provided for @otpVerifyButton.
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get otpVerifyButton;

  /// No description provided for @otpResend.
  ///
  /// In id, this message translates to:
  /// **'Kirim ulang kode'**
  String get otpResend;

  /// No description provided for @otpResendIn.
  ///
  /// In id, this message translates to:
  /// **'Kirim ulang dalam {seconds} detik'**
  String otpResendIn(int seconds);

  /// No description provided for @otpResent.
  ///
  /// In id, this message translates to:
  /// **'Kode baru sudah dikirim.'**
  String get otpResent;

  /// No description provided for @authErrorCancelled.
  ///
  /// In id, this message translates to:
  /// **'Login dibatalkan.'**
  String get authErrorCancelled;

  /// No description provided for @authErrorInvalidCode.
  ///
  /// In id, this message translates to:
  /// **'Kode salah atau sudah kedaluwarsa.'**
  String get authErrorInvalidCode;

  /// No description provided for @authErrorTooManyAttempts.
  ///
  /// In id, this message translates to:
  /// **'Terlalu sering mencoba. Tunggu sebentar, lalu coba lagi.'**
  String get authErrorTooManyAttempts;

  /// No description provided for @authErrorNetwork.
  ///
  /// In id, this message translates to:
  /// **'Internet bermasalah. Coba lagi.'**
  String get authErrorNetwork;

  /// No description provided for @authErrorUnknown.
  ///
  /// In id, this message translates to:
  /// **'Ada masalah. Coba lagi.'**
  String get authErrorUnknown;

  /// TalkBack label for the progress bar of the KTP flow.
  ///
  /// In id, this message translates to:
  /// **'Langkah {step} dari {total}'**
  String verifyStepLabel(int step, int total);

  /// No description provided for @ktpTitle.
  ///
  /// In id, this message translates to:
  /// **'Foto KTP kamu'**
  String get ktpTitle;

  /// No description provided for @ktpWhy.
  ///
  /// In id, this message translates to:
  /// **'Supaya pemberi kerja dan pekerja sama-sama aman.'**
  String get ktpWhy;

  /// No description provided for @ktpTipLight.
  ///
  /// In id, this message translates to:
  /// **'Taruh di tempat terang'**
  String get ktpTipLight;

  /// No description provided for @ktpTipFlat.
  ///
  /// In id, this message translates to:
  /// **'KTP utuh, tidak terpotong'**
  String get ktpTipFlat;

  /// No description provided for @ktpTipReadable.
  ///
  /// In id, this message translates to:
  /// **'Semua tulisan terbaca'**
  String get ktpTipReadable;

  /// No description provided for @ktpTakePhoto.
  ///
  /// In id, this message translates to:
  /// **'Foto KTP'**
  String get ktpTakePhoto;

  /// No description provided for @ktpReading.
  ///
  /// In id, this message translates to:
  /// **'Membaca KTP…'**
  String get ktpReading;

  /// No description provided for @ktpCameraError.
  ///
  /// In id, this message translates to:
  /// **'Kamera tidak bisa dibuka. Coba lagi.'**
  String get ktpCameraError;

  /// No description provided for @ktpReadPartial.
  ///
  /// In id, this message translates to:
  /// **'Sebagian data belum terbaca. Isi yang kosong, ya.'**
  String get ktpReadPartial;

  /// No description provided for @reviewTitle.
  ///
  /// In id, this message translates to:
  /// **'Cek data KTP'**
  String get reviewTitle;

  /// No description provided for @reviewHint.
  ///
  /// In id, this message translates to:
  /// **'Ubah kalau ada yang salah.'**
  String get reviewHint;

  /// TalkBack label for the KTP thumbnail.
  ///
  /// In id, this message translates to:
  /// **'Foto KTP kamu'**
  String get reviewKtpPhotoLabel;

  /// No description provided for @reviewRetake.
  ///
  /// In id, this message translates to:
  /// **'Foto ulang'**
  String get reviewRetake;

  /// No description provided for @reviewNikLabel.
  ///
  /// In id, this message translates to:
  /// **'NIK'**
  String get reviewNikLabel;

  /// No description provided for @reviewNikError.
  ///
  /// In id, this message translates to:
  /// **'NIK harus 16 angka.'**
  String get reviewNikError;

  /// No description provided for @reviewNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama lengkap'**
  String get reviewNameLabel;

  /// No description provided for @reviewNameError.
  ///
  /// In id, this message translates to:
  /// **'Isi nama sesuai KTP.'**
  String get reviewNameError;

  /// No description provided for @reviewBirthDateLabel.
  ///
  /// In id, this message translates to:
  /// **'Tanggal lahir'**
  String get reviewBirthDateLabel;

  /// No description provided for @reviewBirthDatePick.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal'**
  String get reviewBirthDatePick;

  /// No description provided for @reviewBirthDateError.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal lahir.'**
  String get reviewBirthDateError;

  /// No description provided for @reviewBirthDateFuture.
  ///
  /// In id, this message translates to:
  /// **'Tanggal lahir belum benar.'**
  String get reviewBirthDateFuture;

  /// No description provided for @selfieTitle.
  ///
  /// In id, this message translates to:
  /// **'Foto wajah kamu'**
  String get selfieTitle;

  /// No description provided for @selfieTipFace.
  ///
  /// In id, this message translates to:
  /// **'Wajah terlihat jelas'**
  String get selfieTipFace;

  /// No description provided for @selfieTipNoMask.
  ///
  /// In id, this message translates to:
  /// **'Tanpa masker dan kacamata hitam'**
  String get selfieTipNoMask;

  /// Honest label: face match is simulated in the prototype (Langkah 0, no. 13).
  ///
  /// In id, this message translates to:
  /// **'Dua foto untuk memastikan wajahmu asli. Pencocokan dengan foto KTP masih simulasi (versi uji coba).'**
  String get selfieSimulationNote;

  /// No description provided for @selfieTakePhoto.
  ///
  /// In id, this message translates to:
  /// **'Foto wajah & kirim'**
  String get selfieTakePhoto;

  /// No description provided for @selfieSending.
  ///
  /// In id, this message translates to:
  /// **'Mengirim data…'**
  String get selfieSending;

  /// No description provided for @verifyErrorNikTaken.
  ///
  /// In id, this message translates to:
  /// **'NIK ini sudah dipakai akun lain.'**
  String get verifyErrorNikTaken;

  /// No description provided for @verifyErrorInvalid.
  ///
  /// In id, this message translates to:
  /// **'Data belum lengkap. Cek lagi data KTP kamu.'**
  String get verifyErrorInvalid;

  /// No description provided for @verifyErrorNetwork.
  ///
  /// In id, this message translates to:
  /// **'Internet bermasalah. Coba lagi.'**
  String get verifyErrorNetwork;

  /// No description provided for @verifyErrorUnknown.
  ///
  /// In id, this message translates to:
  /// **'Data belum terkirim. Coba lagi.'**
  String get verifyErrorUnknown;

  /// No description provided for @resultVerifiedTitle.
  ///
  /// In id, this message translates to:
  /// **'Akun kamu sudah terverifikasi'**
  String get resultVerifiedTitle;

  /// No description provided for @resultVerifiedBody.
  ///
  /// In id, this message translates to:
  /// **'Sekarang kamu bisa cari kerja dan pasang lowongan.'**
  String get resultVerifiedBody;

  /// No description provided for @resultPendingTitle.
  ///
  /// In id, this message translates to:
  /// **'Data kamu sedang dicek'**
  String get resultPendingTitle;

  /// No description provided for @resultPendingBody.
  ///
  /// In id, this message translates to:
  /// **'Biasanya tidak lama. Sambil menunggu, kamu bisa lihat-lihat lowongan.'**
  String get resultPendingBody;

  /// No description provided for @resultRejectedTitle.
  ///
  /// In id, this message translates to:
  /// **'Maaf, umur kamu belum 18 tahun'**
  String get resultRejectedTitle;

  /// No description provided for @resultRejectedBody.
  ///
  /// In id, this message translates to:
  /// **'UpahGo hanya untuk pengguna 18 tahun ke atas.'**
  String get resultRejectedBody;

  /// No description provided for @obProgressLabel.
  ///
  /// In id, this message translates to:
  /// **'Langkah {step} dari {total}'**
  String obProgressLabel(int step, int total);

  /// No description provided for @obQName.
  ///
  /// In id, this message translates to:
  /// **'Halo! Namamu sudah benar?'**
  String get obQName;

  /// No description provided for @obQNameEmpty.
  ///
  /// In id, this message translates to:
  /// **'Halo! Siapa namamu?'**
  String get obQNameEmpty;

  /// No description provided for @obNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama'**
  String get obNameLabel;

  /// No description provided for @obQDistrict.
  ///
  /// In id, this message translates to:
  /// **'Kamu tinggal di kecamatan dan kota mana?'**
  String get obQDistrict;

  /// No description provided for @obDistrictLabel.
  ///
  /// In id, this message translates to:
  /// **'Kecamatan, kota'**
  String get obDistrictLabel;

  /// No description provided for @obUseLocation.
  ///
  /// In id, this message translates to:
  /// **'Pakai lokasiku'**
  String get obUseLocation;

  /// No description provided for @obLocationSaved.
  ///
  /// In id, this message translates to:
  /// **'Titik lokasi tersimpan'**
  String get obLocationSaved;

  /// No description provided for @obLocationFailed.
  ///
  /// In id, this message translates to:
  /// **'Lokasi tidak bisa diambil. Tanpa titik lokasi, jarak lowongan tidak bisa dihitung.'**
  String get obLocationFailed;

  /// No description provided for @obQConsent.
  ///
  /// In id, this message translates to:
  /// **'Boleh ceritamu diproses layanan AI untuk menyusun profil?'**
  String get obQConsent;

  /// No description provided for @obConsentDetail.
  ///
  /// In id, this message translates to:
  /// **'Yang dikirim hanya jawabanmu tentang kerja dan keahlian. Nama, NIK, nomor HP, dan lokasi dari profilmu tidak ikut dikirim.'**
  String get obConsentDetail;

  /// No description provided for @obConsentAccept.
  ///
  /// In id, this message translates to:
  /// **'Setuju'**
  String get obConsentAccept;

  /// No description provided for @obQExperience.
  ///
  /// In id, this message translates to:
  /// **'Ceritakan pekerjaan yang pernah kamu lakukan. Contoh: \"3 tahun jadi ART, bisa masak dan setrika.\"'**
  String get obQExperience;

  /// No description provided for @obQSkills.
  ///
  /// In id, this message translates to:
  /// **'Ini keahlianmu. Ada lagi?'**
  String get obQSkills;

  /// No description provided for @obQAbout.
  ///
  /// In id, this message translates to:
  /// **'Ceritakan sedikit tentang dirimu.'**
  String get obQAbout;

  /// No description provided for @obQEducation.
  ///
  /// In id, this message translates to:
  /// **'Pendidikan terakhirmu apa?'**
  String get obQEducation;

  /// No description provided for @obQCertification.
  ///
  /// In id, this message translates to:
  /// **'Punya sertifikat? Tulis namanya.'**
  String get obQCertification;

  /// No description provided for @obAnswerLabel.
  ///
  /// In id, this message translates to:
  /// **'Tulis di sini'**
  String get obAnswerLabel;

  /// No description provided for @obAddSkillLabel.
  ///
  /// In id, this message translates to:
  /// **'Keahlian lain'**
  String get obAddSkillLabel;

  /// No description provided for @obSend.
  ///
  /// In id, this message translates to:
  /// **'Kirim'**
  String get obSend;

  /// No description provided for @obSpeak.
  ///
  /// In id, this message translates to:
  /// **'Bicara'**
  String get obSpeak;

  /// No description provided for @obStopSpeaking.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get obStopSpeaking;

  /// No description provided for @obSpeechUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Suara belum bisa dipakai. Ketik saja, ya.'**
  String get obSpeechUnavailable;

  /// No description provided for @obSkip.
  ///
  /// In id, this message translates to:
  /// **'Lewati dulu'**
  String get obSkip;

  /// No description provided for @obUseForm.
  ///
  /// In id, this message translates to:
  /// **'Isi lewat formulir'**
  String get obUseForm;

  /// No description provided for @obSkipped.
  ///
  /// In id, this message translates to:
  /// **'Lewati dulu'**
  String get obSkipped;

  /// No description provided for @obThinking.
  ///
  /// In id, this message translates to:
  /// **'Sedang memahami jawabanmu…'**
  String get obThinking;

  /// No description provided for @obNotUnderstood.
  ///
  /// In id, this message translates to:
  /// **'Belum tertangkap. Sebutkan pekerjaan atau keahlian, contoh: \"cuci baju, jaga warung\".'**
  String get obNotUnderstood;

  /// No description provided for @obAiUnavailable.
  ///
  /// In id, this message translates to:
  /// **'AI sedang tidak bisa dipakai. Coba lagi atau isi lewat formulir.'**
  String get obAiUnavailable;

  /// No description provided for @obDailyLimit.
  ///
  /// In id, this message translates to:
  /// **'Batas chat hari ini habis. Isi lewat formulir, ya.'**
  String get obDailyLimit;

  /// No description provided for @obSkillRequired.
  ///
  /// In id, this message translates to:
  /// **'Isi minimal satu keahlian.'**
  String get obSkillRequired;

  /// No description provided for @obSaveFailed.
  ///
  /// In id, this message translates to:
  /// **'Belum tersimpan. Cek internet, lalu coba lagi.'**
  String get obSaveFailed;

  /// No description provided for @obSummaryTitle.
  ///
  /// In id, this message translates to:
  /// **'Cek profilmu'**
  String get obSummaryTitle;

  /// No description provided for @obSummaryName.
  ///
  /// In id, this message translates to:
  /// **'Nama'**
  String get obSummaryName;

  /// No description provided for @obSummarySkills.
  ///
  /// In id, this message translates to:
  /// **'Keahlian'**
  String get obSummarySkills;

  /// No description provided for @obSummaryExperiences.
  ///
  /// In id, this message translates to:
  /// **'Pengalaman'**
  String get obSummaryExperiences;

  /// No description provided for @obSummaryNoExperience.
  ///
  /// In id, this message translates to:
  /// **'Belum ada.'**
  String get obSummaryNoExperience;

  /// No description provided for @obAddExperience.
  ///
  /// In id, this message translates to:
  /// **'Tambah pengalaman'**
  String get obAddExperience;

  /// No description provided for @obExperienceTitle.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan'**
  String get obExperienceTitle;

  /// No description provided for @obExperienceMonths.
  ///
  /// In id, this message translates to:
  /// **'Lama (bulan)'**
  String get obExperienceMonths;

  /// No description provided for @obAddCertification.
  ///
  /// In id, this message translates to:
  /// **'Tambah sertifikat'**
  String get obAddCertification;

  /// No description provided for @obSummaryCertifications.
  ///
  /// In id, this message translates to:
  /// **'Sertifikat'**
  String get obSummaryCertifications;

  /// No description provided for @obSummaryAbout.
  ///
  /// In id, this message translates to:
  /// **'Tentang dirimu'**
  String get obSummaryAbout;

  /// No description provided for @obSummaryEducation.
  ///
  /// In id, this message translates to:
  /// **'Pendidikan'**
  String get obSummaryEducation;

  /// No description provided for @obAdd.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get obAdd;

  /// No description provided for @obCancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get obCancel;

  /// No description provided for @obRemove.
  ///
  /// In id, this message translates to:
  /// **'Hapus {item}'**
  String obRemove(String item);

  /// No description provided for @removeConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus {item}?'**
  String removeConfirmTitle(String item);

  /// No description provided for @removeSkillBody.
  ///
  /// In id, this message translates to:
  /// **'Keahlian ini tidak akan tampil di CV-mu.'**
  String get removeSkillBody;

  /// No description provided for @removeExperienceBody.
  ///
  /// In id, this message translates to:
  /// **'Pengalaman ini tidak akan tampil di CV-mu.'**
  String get removeExperienceBody;

  /// No description provided for @removeCertificationBody.
  ///
  /// In id, this message translates to:
  /// **'Sertifikat ini tidak akan tampil di profilmu.'**
  String get removeCertificationBody;

  /// No description provided for @removeConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get removeConfirm;

  /// No description provided for @obMonths.
  ///
  /// In id, this message translates to:
  /// **'{months} bulan'**
  String obMonths(int months);

  /// No description provided for @obSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get obSave;

  /// No description provided for @obIncomplete.
  ///
  /// In id, this message translates to:
  /// **'Isi nama, domisili, dan minimal satu keahlian.'**
  String get obIncomplete;

  /// No description provided for @eduSd.
  ///
  /// In id, this message translates to:
  /// **'SD'**
  String get eduSd;

  /// No description provided for @eduSmp.
  ///
  /// In id, this message translates to:
  /// **'SMP'**
  String get eduSmp;

  /// No description provided for @eduSmaSmk.
  ///
  /// In id, this message translates to:
  /// **'SMA/SMK'**
  String get eduSmaSmk;

  /// No description provided for @eduD3.
  ///
  /// In id, this message translates to:
  /// **'D3'**
  String get eduD3;

  /// No description provided for @eduS1.
  ///
  /// In id, this message translates to:
  /// **'S1'**
  String get eduS1;

  /// No description provided for @eduOther.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get eduOther;

  /// No description provided for @postFab.
  ///
  /// In id, this message translates to:
  /// **'Posting'**
  String get postFab;

  /// No description provided for @postTitle.
  ///
  /// In id, this message translates to:
  /// **'Posting lowongan'**
  String get postTitle;

  /// No description provided for @postDescribe.
  ///
  /// In id, this message translates to:
  /// **'Ceritakan pekerjaan yang kamu butuhkan.'**
  String get postDescribe;

  /// No description provided for @postExample.
  ///
  /// In id, this message translates to:
  /// **'Contoh: \"Butuh 2 orang cuci piring di warung, Sabtu jam 10 sampai 4 sore, Rp 100.000 per orang.\"'**
  String get postExample;

  /// No description provided for @postUseAi.
  ///
  /// In id, this message translates to:
  /// **'Susun lowongan'**
  String get postUseAi;

  /// No description provided for @postHowTitle.
  ///
  /// In id, this message translates to:
  /// **'Mau buat lowongan dengan cara apa?'**
  String get postHowTitle;

  /// No description provided for @postHowBody.
  ///
  /// In id, this message translates to:
  /// **'Pilih yang paling mudah untukmu. Kamu tetap bisa mengecek dan mengubah semuanya sebelum diposting.'**
  String get postHowBody;

  /// No description provided for @postAiChoiceBody.
  ///
  /// In id, this message translates to:
  /// **'Ceritakan dengan suara, AI menyusun lowongannya.'**
  String get postAiChoiceBody;

  /// No description provided for @postFormChoiceBody.
  ///
  /// In id, this message translates to:
  /// **'Isi sendiri judul, waktu, tempat, dan upah.'**
  String get postFormChoiceBody;

  /// No description provided for @postSectionJob.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan'**
  String get postSectionJob;

  /// No description provided for @postSectionPlaceTime.
  ///
  /// In id, this message translates to:
  /// **'Tempat dan waktu'**
  String get postSectionPlaceTime;

  /// No description provided for @postSectionWage.
  ///
  /// In id, this message translates to:
  /// **'Pekerja dan upah'**
  String get postSectionWage;

  /// No description provided for @postSectionDetail.
  ///
  /// In id, this message translates to:
  /// **'Tugas dan syarat'**
  String get postSectionDetail;

  /// No description provided for @postConsent.
  ///
  /// In id, this message translates to:
  /// **'Boleh ceritamu diproses layanan AI untuk menyusun lowongan?'**
  String get postConsent;

  /// No description provided for @postConsentDetail.
  ///
  /// In id, this message translates to:
  /// **'Yang dikirim hanya cerita yang kamu tulis di sini. Jangan tulis nomor HP.'**
  String get postConsentDetail;

  /// No description provided for @postNeedVerified.
  ///
  /// In id, this message translates to:
  /// **'Akunmu belum terverifikasi. Kamu bisa posting setelah data KTP disetujui.'**
  String get postNeedVerified;

  /// No description provided for @postThinking.
  ///
  /// In id, this message translates to:
  /// **'Sedang memahami ceritamu…'**
  String get postThinking;

  /// No description provided for @postAiNothing.
  ///
  /// In id, this message translates to:
  /// **'Belum tertangkap. Tulis jenis pekerjaannya, atau isi lewat formulir.'**
  String get postAiNothing;

  /// No description provided for @postPreview.
  ///
  /// In id, this message translates to:
  /// **'Cek lowongan'**
  String get postPreview;

  /// No description provided for @postSubmit.
  ///
  /// In id, this message translates to:
  /// **'Posting saja'**
  String get postSubmit;

  /// No description provided for @postIncomplete.
  ///
  /// In id, this message translates to:
  /// **'Lengkapi dulu: {fields}.'**
  String postIncomplete(String fields);

  /// No description provided for @postGreenHint.
  ///
  /// In id, this message translates to:
  /// **'Sepertinya ini pekerjaan Hijau ({category}). Pilih kalau cocok.'**
  String postGreenHint(String category);

  /// No description provided for @postTotal.
  ///
  /// In id, this message translates to:
  /// **'Total: {total}'**
  String postTotal(String total);

  /// No description provided for @postRejected.
  ///
  /// In id, this message translates to:
  /// **'Lowongan ditolak: pelamar tidak boleh diminta membayar apa pun.'**
  String get postRejected;

  /// No description provided for @postHeldTitle.
  ///
  /// In id, this message translates to:
  /// **'Lowongan sedang dicek'**
  String get postHeldTitle;

  /// No description provided for @postHeldBody.
  ///
  /// In id, this message translates to:
  /// **'Ada kata yang perlu diperiksa admin. Lowongan tampil setelah disetujui.'**
  String get postHeldBody;

  /// No description provided for @postDoneTitle.
  ///
  /// In id, this message translates to:
  /// **'Lowongan sudah tayang'**
  String get postDoneTitle;

  /// No description provided for @postDoneBody.
  ///
  /// In id, this message translates to:
  /// **'Pekerja di sekitar bisa melihat dan melamar.'**
  String get postDoneBody;

  /// No description provided for @postRestricted.
  ///
  /// In id, this message translates to:
  /// **'Kamu sedang tidak bisa posting karena beberapa pembayaran tidak diselesaikan.'**
  String get postRestricted;

  /// No description provided for @postStartPast.
  ///
  /// In id, this message translates to:
  /// **'Waktu mulai sudah lewat. Pilih waktu lain.'**
  String get postStartPast;

  /// No description provided for @postFailed.
  ///
  /// In id, this message translates to:
  /// **'Belum terkirim. Cek internet, lalu coba lagi.'**
  String get postFailed;

  /// No description provided for @postBackHome.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get postBackHome;

  /// No description provided for @fieldTitle.
  ///
  /// In id, this message translates to:
  /// **'Judul'**
  String get fieldTitle;

  /// No description provided for @fieldCategory.
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get fieldCategory;

  /// No description provided for @fieldLocation.
  ///
  /// In id, this message translates to:
  /// **'Lokasi kerja'**
  String get fieldLocation;

  /// No description provided for @fieldAddress.
  ///
  /// In id, this message translates to:
  /// **'Alamat lengkap'**
  String get fieldAddress;

  /// No description provided for @fieldDistrict.
  ///
  /// In id, this message translates to:
  /// **'Kecamatan, kota'**
  String get fieldDistrict;

  /// No description provided for @fieldPoint.
  ///
  /// In id, this message translates to:
  /// **'Pakai lokasiku sebagai titik kerja'**
  String get fieldPoint;

  /// No description provided for @fieldPointNote.
  ///
  /// In id, this message translates to:
  /// **'Tekan saat kamu ada di tempat kerja.'**
  String get fieldPointNote;

  /// No description provided for @fieldWorkers.
  ///
  /// In id, this message translates to:
  /// **'Jumlah pekerja'**
  String get fieldWorkers;

  /// No description provided for @fieldResponsibilities.
  ///
  /// In id, this message translates to:
  /// **'Tugas (satu per baris)'**
  String get fieldResponsibilities;

  /// No description provided for @fieldQualifications.
  ///
  /// In id, this message translates to:
  /// **'Syarat (opsional)'**
  String get fieldQualifications;

  /// No description provided for @fieldDescription.
  ///
  /// In id, this message translates to:
  /// **'Deskripsi (opsional)'**
  String get fieldDescription;

  /// No description provided for @fieldJobType.
  ///
  /// In id, this message translates to:
  /// **'Jenis kerja'**
  String get fieldJobType;

  /// No description provided for @jobTypeDaily.
  ///
  /// In id, this message translates to:
  /// **'Harian'**
  String get jobTypeDaily;

  /// No description provided for @jobTypeContract.
  ///
  /// In id, this message translates to:
  /// **'Kontrak'**
  String get jobTypeContract;

  /// No description provided for @fieldDates.
  ///
  /// In id, this message translates to:
  /// **'Tanggal'**
  String get fieldDates;

  /// No description provided for @fieldStartDate.
  ///
  /// In id, this message translates to:
  /// **'Mulai'**
  String get fieldStartDate;

  /// No description provided for @fieldEndDate.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get fieldEndDate;

  /// No description provided for @fieldHours.
  ///
  /// In id, this message translates to:
  /// **'Jam kerja'**
  String get fieldHours;

  /// No description provided for @fieldStartTime.
  ///
  /// In id, this message translates to:
  /// **'Jam mulai'**
  String get fieldStartTime;

  /// No description provided for @fieldEndTime.
  ///
  /// In id, this message translates to:
  /// **'Jam selesai'**
  String get fieldEndTime;

  /// No description provided for @fieldWage.
  ///
  /// In id, this message translates to:
  /// **'Upah per orang'**
  String get fieldWage;

  /// No description provided for @fieldChoose.
  ///
  /// In id, this message translates to:
  /// **'Pilih'**
  String get fieldChoose;

  /// No description provided for @catHouseholdCleaning.
  ///
  /// In id, this message translates to:
  /// **'Bersih rumah'**
  String get catHouseholdCleaning;

  /// No description provided for @catCooking.
  ///
  /// In id, this message translates to:
  /// **'Masak'**
  String get catCooking;

  /// No description provided for @catChildcare.
  ///
  /// In id, this message translates to:
  /// **'Jaga anak'**
  String get catChildcare;

  /// No description provided for @catElderlyCare.
  ///
  /// In id, this message translates to:
  /// **'Dampingi lansia'**
  String get catElderlyCare;

  /// No description provided for @catLaundry.
  ///
  /// In id, this message translates to:
  /// **'Laundry'**
  String get catLaundry;

  /// No description provided for @catShopAssistant.
  ///
  /// In id, this message translates to:
  /// **'Jaga toko'**
  String get catShopAssistant;

  /// No description provided for @catEventHelper.
  ///
  /// In id, this message translates to:
  /// **'Bantu acara'**
  String get catEventHelper;

  /// No description provided for @catMovingLabor.
  ///
  /// In id, this message translates to:
  /// **'Angkat barang'**
  String get catMovingLabor;

  /// No description provided for @catConstructionPainting.
  ///
  /// In id, this message translates to:
  /// **'Tukang & cat'**
  String get catConstructionPainting;

  /// No description provided for @catWasteManagement.
  ///
  /// In id, this message translates to:
  /// **'Kelola sampah'**
  String get catWasteManagement;

  /// No description provided for @catRepairService.
  ///
  /// In id, this message translates to:
  /// **'Servis & reparasi'**
  String get catRepairService;

  /// No description provided for @catComposting.
  ///
  /// In id, this message translates to:
  /// **'Kompos'**
  String get catComposting;

  /// No description provided for @catGreening.
  ///
  /// In id, this message translates to:
  /// **'Penghijauan'**
  String get catGreening;

  /// No description provided for @catUrbanFarming.
  ///
  /// In id, this message translates to:
  /// **'Kebun kota'**
  String get catUrbanFarming;

  /// No description provided for @catEnvironmentCleanup.
  ///
  /// In id, this message translates to:
  /// **'Bersih lingkungan'**
  String get catEnvironmentCleanup;

  /// No description provided for @catOther.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get catOther;

  /// No description provided for @greenLabel.
  ///
  /// In id, this message translates to:
  /// **'Hijau'**
  String get greenLabel;

  /// No description provided for @commonLoadError.
  ///
  /// In id, this message translates to:
  /// **'Belum bisa dimuat. Cek internetmu.'**
  String get commonLoadError;

  /// No description provided for @navHome.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get navHome;

  /// No description provided for @navWork.
  ///
  /// In id, this message translates to:
  /// **'Kerjaku'**
  String get navWork;

  /// No description provided for @navChat.
  ///
  /// In id, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// No description provided for @navProfile.
  ///
  /// In id, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @homeForYou.
  ///
  /// In id, this message translates to:
  /// **'Untukmu'**
  String get homeForYou;

  /// No description provided for @homeSearch.
  ///
  /// In id, this message translates to:
  /// **'Cari kerja'**
  String get homeSearch;

  /// No description provided for @homeRecommended.
  ///
  /// In id, this message translates to:
  /// **'Rekomendasi untukmu'**
  String get homeRecommended;

  /// No description provided for @homeRecommendedHint.
  ///
  /// In id, this message translates to:
  /// **'Cocok dengan keahlian dan pengalamanmu'**
  String get homeRecommendedHint;

  /// No description provided for @homeAllJobs.
  ///
  /// In id, this message translates to:
  /// **'Semua lowongan'**
  String get homeAllJobs;

  /// No description provided for @homeCategories.
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get homeCategories;

  /// No description provided for @matchShortTag.
  ///
  /// In id, this message translates to:
  /// **'Cocok'**
  String get matchShortTag;

  /// No description provided for @homeEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada lowongan di sini'**
  String get homeEmpty;

  /// No description provided for @radiusKm.
  ///
  /// In id, this message translates to:
  /// **'Jarak {km} km'**
  String radiusKm(int km);

  /// No description provided for @radiusFilter.
  ///
  /// In id, this message translates to:
  /// **'Jarak'**
  String get radiusFilter;

  /// No description provided for @chatHint.
  ///
  /// In id, this message translates to:
  /// **'Ketik pesan'**
  String get chatHint;

  /// No description provided for @chatToday.
  ///
  /// In id, this message translates to:
  /// **'Hari ini'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In id, this message translates to:
  /// **'Kemarin'**
  String get chatYesterday;

  /// No description provided for @chatSearchName.
  ///
  /// In id, this message translates to:
  /// **'Cari nama'**
  String get chatSearchName;

  /// No description provided for @chatSearchMessages.
  ///
  /// In id, this message translates to:
  /// **'Cari pesan'**
  String get chatSearchMessages;

  /// No description provided for @chatSearchClose.
  ///
  /// In id, this message translates to:
  /// **'Tutup pencarian'**
  String get chatSearchClose;

  /// No description provided for @chatNoName.
  ///
  /// In id, this message translates to:
  /// **'Nama tidak ditemukan.'**
  String get chatNoName;

  /// No description provided for @chatNoMessage.
  ///
  /// In id, this message translates to:
  /// **'Pesan tidak ditemukan.'**
  String get chatNoMessage;

  /// No description provided for @chatSent.
  ///
  /// In id, this message translates to:
  /// **'Terkirim'**
  String get chatSent;

  /// No description provided for @chatRead.
  ///
  /// In id, this message translates to:
  /// **'Dibaca'**
  String get chatRead;

  /// No description provided for @profilePhotoLabel.
  ///
  /// In id, this message translates to:
  /// **'Foto profil'**
  String get profilePhotoLabel;

  /// No description provided for @profilePhotoChange.
  ///
  /// In id, this message translates to:
  /// **'Ubah foto profil'**
  String get profilePhotoChange;

  /// No description provided for @profilePhotoFailed.
  ///
  /// In id, this message translates to:
  /// **'Foto gagal disimpan. Coba lagi.'**
  String get profilePhotoFailed;

  /// No description provided for @radiusAny.
  ///
  /// In id, this message translates to:
  /// **'Semua jarak'**
  String get radiusAny;

  /// No description provided for @jobWage.
  ///
  /// In id, this message translates to:
  /// **'{wage} / orang'**
  String jobWage(String wage);

  /// No description provided for @jobDistanceKm.
  ///
  /// In id, this message translates to:
  /// **'{km} km'**
  String jobDistanceKm(String km);

  /// No description provided for @jobDistanceUnknown.
  ///
  /// In id, this message translates to:
  /// **'jarak belum diketahui'**
  String get jobDistanceUnknown;

  /// No description provided for @jobSlots.
  ///
  /// In id, this message translates to:
  /// **'{left} dari {total} slot kosong'**
  String jobSlots(int left, int total);

  /// No description provided for @jobDetailsTitle.
  ///
  /// In id, this message translates to:
  /// **'Detail pekerjaan'**
  String get jobDetailsTitle;

  /// No description provided for @jobNotMatched.
  ///
  /// In id, this message translates to:
  /// **'Belum sesuai pengalamanmu'**
  String get jobNotMatched;

  /// No description provided for @slotBanner.
  ///
  /// In id, this message translates to:
  /// **'Kuota tersisa: {left} dari {total}'**
  String slotBanner(int left, int total);

  /// No description provided for @jobTasks.
  ///
  /// In id, this message translates to:
  /// **'Tugas'**
  String get jobTasks;

  /// No description provided for @jobRequirements.
  ///
  /// In id, this message translates to:
  /// **'Syarat'**
  String get jobRequirements;

  /// No description provided for @jobNotInterested.
  ///
  /// In id, this message translates to:
  /// **'Tidak tertarik'**
  String get jobNotInterested;

  /// No description provided for @jobGone.
  ///
  /// In id, this message translates to:
  /// **'Lowongan ini sudah tidak tersedia.'**
  String get jobGone;

  /// No description provided for @reasonSkill.
  ///
  /// In id, this message translates to:
  /// **'Cocok: {skill}'**
  String reasonSkill(String skill);

  /// No description provided for @reasonExperience.
  ///
  /// In id, this message translates to:
  /// **'Sesuai pengalamanmu'**
  String get reasonExperience;

  /// No description provided for @profileEdit.
  ///
  /// In id, this message translates to:
  /// **'Ubah profil'**
  String get profileEdit;

  /// No description provided for @errNotVerified.
  ///
  /// In id, this message translates to:
  /// **'Akunmu belum terverifikasi.'**
  String get errNotVerified;

  /// No description provided for @errJobClosed.
  ///
  /// In id, this message translates to:
  /// **'Lowongan ini sudah ditutup.'**
  String get errJobClosed;

  /// No description provided for @errAlreadyApplied.
  ///
  /// In id, this message translates to:
  /// **'Kamu sudah melamar lowongan ini.'**
  String get errAlreadyApplied;

  /// No description provided for @errWageNotConfirmed.
  ///
  /// In id, this message translates to:
  /// **'Pelamar belum menyetujui upah baru.'**
  String get errWageNotConfirmed;

  /// No description provided for @errSlotsFull.
  ///
  /// In id, this message translates to:
  /// **'Slot sudah penuh.'**
  String get errSlotsFull;

  /// No description provided for @errNotAllowed.
  ///
  /// In id, this message translates to:
  /// **'Tindakan ini tidak bisa dilakukan karena status lowongannya sudah berubah. Muat ulang halaman untuk melihat status terbaru.'**
  String get errNotAllowed;

  /// No description provided for @errChatNotOpen.
  ///
  /// In id, this message translates to:
  /// **'Kamu belum bisa memulai chat karena lowongan ini sudah tidak menerima pelamar. Tunggu pemberi kerja mengirim chat lebih dulu, lalu balas dari menu Chat.'**
  String get errChatNotOpen;

  /// No description provided for @errServerRefused.
  ///
  /// In id, this message translates to:
  /// **'Permintaan ini ditolak sistem, bukan karena internet. Muat ulang halaman lalu coba lagi.'**
  String get errServerRefused;

  /// No description provided for @appSubmitted.
  ///
  /// In id, this message translates to:
  /// **'Lamaran terkirim'**
  String get appSubmitted;

  /// No description provided for @appAccepted.
  ///
  /// In id, this message translates to:
  /// **'Diterima'**
  String get appAccepted;

  /// No description provided for @appRejected.
  ///
  /// In id, this message translates to:
  /// **'Belum diterima'**
  String get appRejected;

  /// No description provided for @appWithdrawn.
  ///
  /// In id, this message translates to:
  /// **'Dibatalkan'**
  String get appWithdrawn;

  /// No description provided for @jobStatusDraft.
  ///
  /// In id, this message translates to:
  /// **'Draf'**
  String get jobStatusDraft;

  /// No description provided for @jobStatusOpen.
  ///
  /// In id, this message translates to:
  /// **'Dibuka'**
  String get jobStatusOpen;

  /// No description provided for @jobStatusAwaiting.
  ///
  /// In id, this message translates to:
  /// **'Menunggu pembayaran'**
  String get jobStatusAwaiting;

  /// No description provided for @jobStatusInProgress.
  ///
  /// In id, this message translates to:
  /// **'Berjalan'**
  String get jobStatusInProgress;

  /// No description provided for @jobStatusCompleted.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get jobStatusCompleted;

  /// No description provided for @jobStatusCancelled.
  ///
  /// In id, this message translates to:
  /// **'Dibatalkan'**
  String get jobStatusCancelled;

  /// No description provided for @jobStatusExpired.
  ///
  /// In id, this message translates to:
  /// **'Kedaluwarsa'**
  String get jobStatusExpired;

  /// No description provided for @applyButton.
  ///
  /// In id, this message translates to:
  /// **'Lamar'**
  String get applyButton;

  /// No description provided for @applyWithdraw.
  ///
  /// In id, this message translates to:
  /// **'Batalkan lamaran'**
  String get applyWithdraw;

  /// No description provided for @cvTitle.
  ///
  /// In id, this message translates to:
  /// **'CV kamu'**
  String get cvTitle;

  /// No description provided for @cvSummary.
  ///
  /// In id, this message translates to:
  /// **'Berdomisili di {district}. Memiliki keahlian di bidang {skills}.'**
  String cvSummary(String district, String skills);

  /// No description provided for @applyAgreeWage.
  ///
  /// In id, this message translates to:
  /// **'Dengan mengirim, kamu setuju upah {wage} per orang.'**
  String applyAgreeWage(String wage);

  /// No description provided for @applySend.
  ///
  /// In id, this message translates to:
  /// **'Kirim lamaran'**
  String get applySend;

  /// No description provided for @applyConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Kirim lamaran?'**
  String get applyConfirmTitle;

  /// No description provided for @applyConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Lamaran untuk {title} dikirim dengan upah {wage}. Pastikan CV-mu sudah benar.'**
  String applyConfirmBody(String title, String wage);

  /// No description provided for @applyNeedSummary.
  ///
  /// In id, this message translates to:
  /// **'Tulis ringkasan diri minimal {min} huruf.'**
  String applyNeedSummary(int min);

  /// No description provided for @applyNeedSkill.
  ///
  /// In id, this message translates to:
  /// **'Tambahkan minimal satu keahlian sebelum melamar.'**
  String get applyNeedSkill;

  /// No description provided for @applyAgreeOwnWage.
  ///
  /// In id, this message translates to:
  /// **'Upah hasil nego kamu: {wage}. Dengan mengirim, kamu setuju upah ini.'**
  String applyAgreeOwnWage(String wage);

  /// No description provided for @wageChanged.
  ///
  /// In id, this message translates to:
  /// **'Upah berubah jadi {wage}. Setuju?'**
  String wageChanged(String wage);

  /// No description provided for @wageAgree.
  ///
  /// In id, this message translates to:
  /// **'Setuju upah baru'**
  String get wageAgree;

  /// No description provided for @wageDecline.
  ///
  /// In id, this message translates to:
  /// **'Tidak setuju'**
  String get wageDecline;

  /// No description provided for @wageNeedsAnswer.
  ///
  /// In id, this message translates to:
  /// **'Upah berubah, jawab dulu'**
  String get wageNeedsAnswer;

  /// No description provided for @wageWaiting.
  ///
  /// In id, this message translates to:
  /// **'Menunggu persetujuan upah baru'**
  String get wageWaiting;

  /// No description provided for @workApplied.
  ///
  /// In id, this message translates to:
  /// **'Lamaranku'**
  String get workApplied;

  /// No description provided for @workPosted.
  ///
  /// In id, this message translates to:
  /// **'Lowonganku'**
  String get workPosted;

  /// No description provided for @workInvites.
  ///
  /// In id, this message translates to:
  /// **'Undangan'**
  String get workInvites;

  /// No description provided for @viewApplicants.
  ///
  /// In id, this message translates to:
  /// **'Lihat pelamar'**
  String get viewApplicants;

  /// No description provided for @manageJobButton.
  ///
  /// In id, this message translates to:
  /// **'Kelola pekerjaan'**
  String get manageJobButton;

  /// No description provided for @myReviews.
  ///
  /// In id, this message translates to:
  /// **'Ulasan saya'**
  String get myReviews;

  /// No description provided for @ratingLabel.
  ///
  /// In id, this message translates to:
  /// **'Rating {rating}'**
  String ratingLabel(String rating);

  /// No description provided for @homeBalance.
  ///
  /// In id, this message translates to:
  /// **'Saldo UpahGo'**
  String get homeBalance;

  /// No description provided for @homeDone.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan selesai'**
  String get homeDone;

  /// No description provided for @workNoApplications.
  ///
  /// In id, this message translates to:
  /// **'Belum ada lamaran. Cari kerja di Beranda.'**
  String get workNoApplications;

  /// No description provided for @workNoJobs.
  ///
  /// In id, this message translates to:
  /// **'Belum ada lowongan. Tekan Posting di Beranda.'**
  String get workNoJobs;

  /// No description provided for @workFilterEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada yang cocok dengan filter ini.'**
  String get workFilterEmpty;

  /// No description provided for @filterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get filterAll;

  /// No description provided for @filterInProcess.
  ///
  /// In id, this message translates to:
  /// **'Diproses'**
  String get filterInProcess;

  /// No description provided for @filterRunning.
  ///
  /// In id, this message translates to:
  /// **'Berjalan'**
  String get filterRunning;

  /// No description provided for @filterDone.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get filterDone;

  /// No description provided for @filterClosed.
  ///
  /// In id, this message translates to:
  /// **'Ditolak/Batal'**
  String get filterClosed;

  /// No description provided for @filterAwaitingPayment.
  ///
  /// In id, this message translates to:
  /// **'Menunggu bayar'**
  String get filterAwaitingPayment;

  /// No description provided for @workersNeeded.
  ///
  /// In id, this message translates to:
  /// **'Butuh {count} pekerja'**
  String workersNeeded(int count);

  /// No description provided for @stageAccepted.
  ///
  /// In id, this message translates to:
  /// **'Diterima, menunggu pembayaran'**
  String get stageAccepted;

  /// No description provided for @stageWorking.
  ///
  /// In id, this message translates to:
  /// **'Upah aman, siap bekerja'**
  String get stageWorking;

  /// No description provided for @stagePaidOut.
  ///
  /// In id, this message translates to:
  /// **'Selesai, upah masuk saldo'**
  String get stagePaidOut;

  /// No description provided for @applicantsTitle.
  ///
  /// In id, this message translates to:
  /// **'Pelamar'**
  String get applicantsTitle;

  /// No description provided for @manageJobTitle.
  ///
  /// In id, this message translates to:
  /// **'Kelola pekerjaan'**
  String get manageJobTitle;

  /// No description provided for @manageWageSafe.
  ///
  /// In id, this message translates to:
  /// **'Upah sudah dibayar dan disimpan aman oleh UpahGo. Upah baru dikirim ke pekerja setelah pekerjaan selesai.'**
  String get manageWageSafe;

  /// No description provided for @applicantsCount.
  ///
  /// In id, this message translates to:
  /// **'{count} orang'**
  String applicantsCount(int count);

  /// No description provided for @jobSlotsFilled.
  ///
  /// In id, this message translates to:
  /// **'{filled} dari {total} pekerja diterima'**
  String jobSlotsFilled(int filled, int total);

  /// No description provided for @appNew.
  ///
  /// In id, this message translates to:
  /// **'Baru'**
  String get appNew;

  /// No description provided for @applicantAcceptTitle.
  ///
  /// In id, this message translates to:
  /// **'Terima {name}?'**
  String applicantAcceptTitle(String name);

  /// No description provided for @applicantAcceptBody.
  ///
  /// In id, this message translates to:
  /// **'{name} akan bekerja di lowongan ini dengan upah {wage}.'**
  String applicantAcceptBody(String name, String wage);

  /// No description provided for @applicantRejectTitle.
  ///
  /// In id, this message translates to:
  /// **'Tolak {name}?'**
  String applicantRejectTitle(String name);

  /// No description provided for @applicantRejectBody.
  ///
  /// In id, this message translates to:
  /// **'Lamaran {name} ditolak dan tidak bisa diterima lagi.'**
  String applicantRejectBody(String name);

  /// No description provided for @noShowNotYet.
  ///
  /// In id, this message translates to:
  /// **'Pekerja tidak hadir baru bisa dilaporkan setelah jam mulai kerja ({time}).'**
  String noShowNotYet(String time);

  /// No description provided for @applicantsEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pelamar.'**
  String get applicantsEmpty;

  /// No description provided for @applicantAccept.
  ///
  /// In id, this message translates to:
  /// **'Terima'**
  String get applicantAccept;

  /// No description provided for @applicantReject.
  ///
  /// In id, this message translates to:
  /// **'Tolak'**
  String get applicantReject;

  /// No description provided for @orderRecommended.
  ///
  /// In id, this message translates to:
  /// **'Paling cocok'**
  String get orderRecommended;

  /// No description provided for @orderNearest.
  ///
  /// In id, this message translates to:
  /// **'Terdekat'**
  String get orderNearest;

  /// No description provided for @orderRating.
  ///
  /// In id, this message translates to:
  /// **'Rating'**
  String get orderRating;

  /// No description provided for @reasonMonths.
  ///
  /// In id, this message translates to:
  /// **'{months} bulan pengalaman'**
  String reasonMonths(int months);

  /// No description provided for @reasonCompleted.
  ///
  /// In id, this message translates to:
  /// **'{count} kerja selesai'**
  String reasonCompleted(int count);

  /// No description provided for @chatEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada chat.'**
  String get chatEmpty;

  /// No description provided for @chatFilterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get chatFilterAll;

  /// No description provided for @chatFilterUnread.
  ///
  /// In id, this message translates to:
  /// **'Belum dibaca'**
  String get chatFilterUnread;

  /// No description provided for @chatNoUnread.
  ///
  /// In id, this message translates to:
  /// **'Semua chat sudah dibaca.'**
  String get chatNoUnread;

  /// No description provided for @chatUnreadLabel.
  ///
  /// In id, this message translates to:
  /// **'Ada pesan baru'**
  String get chatUnreadLabel;

  /// No description provided for @chatSafety.
  ///
  /// In id, this message translates to:
  /// **'Jangan transfer uang di luar aplikasi.'**
  String get chatSafety;

  /// No description provided for @offerButton.
  ///
  /// In id, this message translates to:
  /// **'Nego upah'**
  String get offerButton;

  /// No description provided for @offerPending.
  ///
  /// In id, this message translates to:
  /// **'Menunggu jawaban'**
  String get offerPending;

  /// No description provided for @offerAccepted.
  ///
  /// In id, this message translates to:
  /// **'Diterima'**
  String get offerAccepted;

  /// No description provided for @offerRejected.
  ///
  /// In id, this message translates to:
  /// **'Ditolak'**
  String get offerRejected;

  /// No description provided for @offerClosed.
  ///
  /// In id, this message translates to:
  /// **'Nego ditutup, lowongan sudah penuh'**
  String get offerClosed;

  /// No description provided for @offerAcceptHint.
  ///
  /// In id, this message translates to:
  /// **'Upah baru hanya berlaku untuk pelamar ini. Pelamar lain tetap dengan upah awal.'**
  String get offerAcceptHint;

  /// No description provided for @chatOffPlatformWarning.
  ///
  /// In id, this message translates to:
  /// **'Hati-hati: jangan bayar atau pindah chat di luar UpahGo. Upah aman hanya lewat aplikasi.'**
  String get chatOffPlatformWarning;

  /// No description provided for @profileStatusVerified.
  ///
  /// In id, this message translates to:
  /// **'Akun terverifikasi'**
  String get profileStatusVerified;

  /// No description provided for @profileStatusPending.
  ///
  /// In id, this message translates to:
  /// **'Data KTP sedang dicek'**
  String get profileStatusPending;

  /// No description provided for @profileStatusRejected.
  ///
  /// In id, this message translates to:
  /// **'Verifikasi ditolak'**
  String get profileStatusRejected;

  /// No description provided for @profileStatusUnverified.
  ///
  /// In id, this message translates to:
  /// **'Akun belum terverifikasi'**
  String get profileStatusUnverified;

  /// No description provided for @profileNoReviews.
  ///
  /// In id, this message translates to:
  /// **'Belum ada ulasan'**
  String get profileNoReviews;

  /// No description provided for @profileRating.
  ///
  /// In id, this message translates to:
  /// **'Rating {rating} ({count} ulasan)'**
  String profileRating(String rating, int count);

  /// No description provided for @profileJobsCompleted.
  ///
  /// In id, this message translates to:
  /// **'{count} pekerjaan selesai'**
  String profileJobsCompleted(int count);

  /// No description provided for @profileGreenContributor.
  ///
  /// In id, this message translates to:
  /// **'Kontributor Hijau • {count} pekerjaan'**
  String profileGreenContributor(int count);

  /// No description provided for @profileGreenInterest.
  ///
  /// In id, this message translates to:
  /// **'Minat pekerjaan Hijau'**
  String get profileGreenInterest;

  /// No description provided for @profileGreenInterestHint.
  ///
  /// In id, this message translates to:
  /// **'Lowongan Hijau tampil lebih atas di Untukmu.'**
  String get profileGreenInterestHint;

  /// No description provided for @profileStatsFailed.
  ///
  /// In id, this message translates to:
  /// **'Data profil belum termuat.'**
  String get profileStatsFailed;

  /// No description provided for @profileSaveFailed.
  ///
  /// In id, this message translates to:
  /// **'Belum tersimpan. Cek internet, lalu coba lagi.'**
  String get profileSaveFailed;

  /// No description provided for @editTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah lowongan'**
  String get editTitle;

  /// No description provided for @editSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan perubahan'**
  String get editSave;

  /// No description provided for @editDoneTitle.
  ///
  /// In id, this message translates to:
  /// **'Perubahan tersimpan'**
  String get editDoneTitle;

  /// No description provided for @editDoneBody.
  ///
  /// In id, this message translates to:
  /// **'Lowongan sudah diperbarui.'**
  String get editDoneBody;

  /// No description provided for @editNotEditable.
  ///
  /// In id, this message translates to:
  /// **'Lowongan ini tidak bisa diubah lagi karena sudah menunggu pembayaran atau ditutup.'**
  String get editNotEditable;

  /// No description provided for @editWorkersBelowAccepted.
  ///
  /// In id, this message translates to:
  /// **'Jumlah pekerja tidak boleh kurang dari pekerja yang sudah diterima.'**
  String get editWorkersBelowAccepted;

  /// No description provided for @editWageHint.
  ///
  /// In id, this message translates to:
  /// **'Kalau upah diubah, pelamar perlu setuju lagi dengan upah baru.'**
  String get editWageHint;

  /// No description provided for @trustCancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get trustCancel;

  /// No description provided for @crewTitle.
  ///
  /// In id, this message translates to:
  /// **'Pekerja'**
  String get crewTitle;

  /// No description provided for @completeHint.
  ///
  /// In id, this message translates to:
  /// **'Tekan Pekerjaan Selesai setelah pekerja selesai, sebaiknya di lokasi kerja.'**
  String get completeHint;

  /// No description provided for @completeButton.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan Selesai'**
  String get completeButton;

  /// No description provided for @completeAllButton.
  ///
  /// In id, this message translates to:
  /// **'Semua pekerjaan selesai'**
  String get completeAllButton;

  /// No description provided for @completeConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan sudah selesai?'**
  String get completeConfirmTitle;

  /// No description provided for @completeConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Upah langsung masuk ke saldo pekerja dan tidak bisa dibatalkan.'**
  String get completeConfirmBody;

  /// No description provided for @workStatusWaiting.
  ///
  /// In id, this message translates to:
  /// **'Menunggu pembayaran'**
  String get workStatusWaiting;

  /// No description provided for @workStatusWorking.
  ///
  /// In id, this message translates to:
  /// **'Sedang bekerja'**
  String get workStatusWorking;

  /// No description provided for @workStatusClaimed.
  ///
  /// In id, this message translates to:
  /// **'Klaim tidak hadir sedang diproses'**
  String get workStatusClaimed;

  /// No description provided for @workStatusReleased.
  ///
  /// In id, this message translates to:
  /// **'Selesai, upah sudah masuk saldo'**
  String get workStatusReleased;

  /// No description provided for @workStatusRefunded.
  ///
  /// In id, this message translates to:
  /// **'Upah dikembalikan'**
  String get workStatusRefunded;

  /// No description provided for @reviewButton.
  ///
  /// In id, this message translates to:
  /// **'Beri ulasan'**
  String get reviewButton;

  /// No description provided for @reviewEmployerButton.
  ///
  /// In id, this message translates to:
  /// **'Ulas pemberi kerja'**
  String get reviewEmployerButton;

  /// No description provided for @reviewDone.
  ///
  /// In id, this message translates to:
  /// **'Ulasan sudah dikirim'**
  String get reviewDone;

  /// No description provided for @reviewComment.
  ///
  /// In id, this message translates to:
  /// **'Komentar (boleh kosong)'**
  String get reviewComment;

  /// No description provided for @reviewVisibility.
  ///
  /// In id, this message translates to:
  /// **'Ulasan tampil setelah kalian berdua mengulas, atau setelah 7 hari.'**
  String get reviewVisibility;

  /// No description provided for @reviewSend.
  ///
  /// In id, this message translates to:
  /// **'Kirim ulasan'**
  String get reviewSend;

  /// No description provided for @reportJob.
  ///
  /// In id, this message translates to:
  /// **'Laporkan lowongan'**
  String get reportJob;

  /// No description provided for @reportUser.
  ///
  /// In id, this message translates to:
  /// **'Laporkan pengguna'**
  String get reportUser;

  /// No description provided for @reportTitle.
  ///
  /// In id, this message translates to:
  /// **'Laporkan'**
  String get reportTitle;

  /// No description provided for @reportPickCategory.
  ///
  /// In id, this message translates to:
  /// **'Pilih masalahnya:'**
  String get reportPickCategory;

  /// No description provided for @reportFraud.
  ///
  /// In id, this message translates to:
  /// **'Penipuan'**
  String get reportFraud;

  /// No description provided for @reportMoneyRequest.
  ///
  /// In id, this message translates to:
  /// **'Minta uang'**
  String get reportMoneyRequest;

  /// No description provided for @reportHarassment.
  ///
  /// In id, this message translates to:
  /// **'Pelecehan'**
  String get reportHarassment;

  /// No description provided for @reportIllegalWork.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan ilegal'**
  String get reportIllegalWork;

  /// No description provided for @reportChildLabor.
  ///
  /// In id, this message translates to:
  /// **'Pekerja anak'**
  String get reportChildLabor;

  /// No description provided for @reportFakeIdentity.
  ///
  /// In id, this message translates to:
  /// **'Identitas palsu'**
  String get reportFakeIdentity;

  /// No description provided for @reportWageMismatch.
  ///
  /// In id, this message translates to:
  /// **'Upah tidak sesuai'**
  String get reportWageMismatch;

  /// No description provided for @reportWageNotReleased.
  ///
  /// In id, this message translates to:
  /// **'Upah tidak dicairkan'**
  String get reportWageNotReleased;

  /// No description provided for @reportGreenMislabel.
  ///
  /// In id, this message translates to:
  /// **'Salah label Hijau'**
  String get reportGreenMislabel;

  /// No description provided for @reportOther.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get reportOther;

  /// No description provided for @reportDescription.
  ///
  /// In id, this message translates to:
  /// **'Ceritakan yang terjadi (boleh kosong)'**
  String get reportDescription;

  /// No description provided for @reportAddPhoto.
  ///
  /// In id, this message translates to:
  /// **'Tambah foto bukti'**
  String get reportAddPhoto;

  /// No description provided for @reportPhoto.
  ///
  /// In id, this message translates to:
  /// **'Foto'**
  String get reportPhoto;

  /// No description provided for @reportSend.
  ///
  /// In id, this message translates to:
  /// **'Kirim laporan'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In id, this message translates to:
  /// **'Laporan terkirim. Admin akan meninjau.'**
  String get reportSent;

  /// No description provided for @errAlreadyReviewed.
  ///
  /// In id, this message translates to:
  /// **'Kamu sudah memberi ulasan.'**
  String get errAlreadyReviewed;

  /// No description provided for @errPaymentNotPaid.
  ///
  /// In id, this message translates to:
  /// **'Upah belum dibayar, jadi belum bisa diselesaikan.'**
  String get errPaymentNotPaid;

  /// No description provided for @errNotReleasable.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan ini belum bisa diselesaikan.'**
  String get errNotReleasable;

  /// No description provided for @reviewDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Ulas {name}'**
  String reviewDialogTitle(String name);

  /// No description provided for @reviewStars.
  ///
  /// In id, this message translates to:
  /// **'{count} bintang'**
  String reviewStars(int count);

  /// No description provided for @cancelJobButton.
  ///
  /// In id, this message translates to:
  /// **'Batalkan lowongan'**
  String get cancelJobButton;

  /// No description provided for @cancelJobConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Batalkan lowongan ini?'**
  String get cancelJobConfirmTitle;

  /// No description provided for @cancelJobConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Lowongan ditutup dan pelamar tidak bisa melamar lagi. Lowongan yang sudah dibayar tidak bisa dibatalkan.'**
  String get cancelJobConfirmBody;

  /// No description provided for @noShowButton.
  ///
  /// In id, this message translates to:
  /// **'Pekerja tidak hadir'**
  String get noShowButton;

  /// No description provided for @noShowConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Upah pekerja ini ditahan dulu. Pekerja punya 24 jam untuk membantah. Kalau tidak dibantah, upahnya kembali ke saldo kamu.'**
  String get noShowConfirmBody;

  /// No description provided for @noShowRebutted.
  ///
  /// In id, this message translates to:
  /// **'Bantahanmu sudah terkirim. Admin akan memutuskan.'**
  String get noShowRebutted;

  /// No description provided for @noShowClosed.
  ///
  /// In id, this message translates to:
  /// **'Klaim tidak hadir sudah diputuskan.'**
  String get noShowClosed;

  /// No description provided for @noShowRebutButton.
  ///
  /// In id, this message translates to:
  /// **'Bantah klaim'**
  String get noShowRebutButton;

  /// No description provided for @noShowRebutHint.
  ///
  /// In id, this message translates to:
  /// **'Ceritakan bahwa kamu hadir, misalnya jam datang'**
  String get noShowRebutHint;

  /// No description provided for @noShowRebutSend.
  ///
  /// In id, this message translates to:
  /// **'Kirim bantahan'**
  String get noShowRebutSend;

  /// No description provided for @walletTitle.
  ///
  /// In id, this message translates to:
  /// **'Saldo UpahGo'**
  String get walletTitle;

  /// No description provided for @walletBalance.
  ///
  /// In id, this message translates to:
  /// **'Saldo'**
  String get walletBalance;

  /// No description provided for @walletWithdraw.
  ///
  /// In id, this message translates to:
  /// **'Tarik saldo'**
  String get walletWithdraw;

  /// No description provided for @walletHistory.
  ///
  /// In id, this message translates to:
  /// **'Riwayat'**
  String get walletHistory;

  /// No description provided for @walletHistoryTitle.
  ///
  /// In id, this message translates to:
  /// **'Riwayat transaksi'**
  String get walletHistoryTitle;

  /// No description provided for @walletBalanceFailed.
  ///
  /// In id, this message translates to:
  /// **'Saldo belum termuat.'**
  String get walletBalanceFailed;

  /// No description provided for @walletEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada transaksi.'**
  String get walletEmpty;

  /// No description provided for @walletHistoryFailed.
  ///
  /// In id, this message translates to:
  /// **'Riwayat belum termuat.'**
  String get walletHistoryFailed;

  /// No description provided for @walletWage.
  ///
  /// In id, this message translates to:
  /// **'Upah masuk'**
  String get walletWage;

  /// No description provided for @walletRefund.
  ///
  /// In id, this message translates to:
  /// **'Uang kembali'**
  String get walletRefund;

  /// No description provided for @walletPayout.
  ///
  /// In id, this message translates to:
  /// **'Penarikan'**
  String get walletPayout;

  /// No description provided for @walletPayoutReversal.
  ///
  /// In id, this message translates to:
  /// **'Penarikan dibatalkan'**
  String get walletPayoutReversal;

  /// No description provided for @walletBank.
  ///
  /// In id, this message translates to:
  /// **'Bank'**
  String get walletBank;

  /// No description provided for @walletEwallet.
  ///
  /// In id, this message translates to:
  /// **'Dompet digital'**
  String get walletEwallet;

  /// No description provided for @walletAmount.
  ///
  /// In id, this message translates to:
  /// **'Jumlah'**
  String get walletAmount;

  /// No description provided for @walletAccountBank.
  ///
  /// In id, this message translates to:
  /// **'Nomor rekening'**
  String get walletAccountBank;

  /// No description provided for @walletAccountEwallet.
  ///
  /// In id, this message translates to:
  /// **'Nomor dompet digital'**
  String get walletAccountEwallet;

  /// No description provided for @walletName.
  ///
  /// In id, this message translates to:
  /// **'Nama pemilik'**
  String get walletName;

  /// No description provided for @walletNameHint.
  ///
  /// In id, this message translates to:
  /// **'Harus sama dengan nama di KTP.'**
  String get walletNameHint;

  /// No description provided for @walletSimulated.
  ///
  /// In id, this message translates to:
  /// **'Versi uji coba: penarikan masih simulasi.'**
  String get walletSimulated;

  /// No description provided for @walletNameMismatch.
  ///
  /// In id, this message translates to:
  /// **'Nama pemilik harus sama dengan nama di KTP.'**
  String get walletNameMismatch;

  /// No description provided for @walletInsufficient.
  ///
  /// In id, this message translates to:
  /// **'Saldo tidak cukup.'**
  String get walletInsufficient;

  /// No description provided for @profileJobTypes.
  ///
  /// In id, this message translates to:
  /// **'Jenis kerja yang dicari'**
  String get profileJobTypes;

  /// No description provided for @myDataTitle.
  ///
  /// In id, this message translates to:
  /// **'Data saya'**
  String get myDataTitle;

  /// No description provided for @myDataIntro.
  ///
  /// In id, this message translates to:
  /// **'Ini data kamu yang disimpan UpahGo. Kamu bisa mengubahnya atau menghapus akun.'**
  String get myDataIntro;

  /// No description provided for @myDataEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum diisi'**
  String get myDataEmpty;

  /// No description provided for @myDataName.
  ///
  /// In id, this message translates to:
  /// **'Nama'**
  String get myDataName;

  /// No description provided for @myDataDistrict.
  ///
  /// In id, this message translates to:
  /// **'Domisili'**
  String get myDataDistrict;

  /// No description provided for @myDataAbout.
  ///
  /// In id, this message translates to:
  /// **'Tentang saya'**
  String get myDataAbout;

  /// No description provided for @myDataEducation.
  ///
  /// In id, this message translates to:
  /// **'Pendidikan'**
  String get myDataEducation;

  /// No description provided for @myDataSkills.
  ///
  /// In id, this message translates to:
  /// **'Keahlian'**
  String get myDataSkills;

  /// No description provided for @myDataExperiences.
  ///
  /// In id, this message translates to:
  /// **'Pengalaman'**
  String get myDataExperiences;

  /// No description provided for @myDataCertifications.
  ///
  /// In id, this message translates to:
  /// **'Sertifikat'**
  String get myDataCertifications;

  /// No description provided for @myDataKtp.
  ///
  /// In id, this message translates to:
  /// **'KTP'**
  String get myDataKtp;

  /// No description provided for @myDataKtpValue.
  ///
  /// In id, this message translates to:
  /// **'NIK disimpan sebagai kode acak. Foto KTP dan selfie dihapus setelah verifikasi selesai.'**
  String get myDataKtpValue;

  /// No description provided for @deleteTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus akun'**
  String get deleteTitle;

  /// No description provided for @deleteExplain.
  ///
  /// In id, this message translates to:
  /// **'Data pribadimu dihapus dan kamu tidak bisa masuk lagi. Riwayat transaksi tetap disimpan tanpa namamu.'**
  String get deleteExplain;

  /// No description provided for @deleteButton.
  ///
  /// In id, this message translates to:
  /// **'Hapus akun'**
  String get deleteButton;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Yakin hapus akun?'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Ini tidak bisa dibatalkan.'**
  String get deleteConfirmBody;

  /// No description provided for @deleteBlockedBalance.
  ///
  /// In id, this message translates to:
  /// **'Tarik dulu semua saldo sebelum menghapus akun.'**
  String get deleteBlockedBalance;

  /// No description provided for @deleteBlockedWork.
  ///
  /// In id, this message translates to:
  /// **'Selesaikan dulu pekerjaan yang sedang berjalan.'**
  String get deleteBlockedWork;

  /// No description provided for @errNotClaimable.
  ///
  /// In id, this message translates to:
  /// **'Klaim belum bisa diajukan untuk pekerja ini.'**
  String get errNotClaimable;

  /// No description provided for @errRebuttalClosed.
  ///
  /// In id, this message translates to:
  /// **'Waktu membantah sudah habis.'**
  String get errRebuttalClosed;

  /// No description provided for @errNotCancellable.
  ///
  /// In id, this message translates to:
  /// **'Lowongan yang sudah dibayar tidak bisa dibatalkan.'**
  String get errNotCancellable;

  /// No description provided for @noShowConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'{name} tidak hadir?'**
  String noShowConfirmTitle(String name);

  /// No description provided for @noShowWorkerNotice.
  ///
  /// In id, this message translates to:
  /// **'Pemberi kerja bilang kamu tidak hadir. Kalau kamu hadir, bantah sebelum {date} jam {time}. Kalau tidak, upah kembali ke pemberi kerja.'**
  String noShowWorkerNotice(String date, String time);

  /// No description provided for @noShowPhotos.
  ///
  /// In id, this message translates to:
  /// **'{count} foto bukti'**
  String noShowPhotos(int count);

  /// No description provided for @walletMinimum.
  ///
  /// In id, this message translates to:
  /// **'Minimal penarikan {amount}.'**
  String walletMinimum(String amount);

  /// No description provided for @walletAmountHint.
  ///
  /// In id, this message translates to:
  /// **'Minimal {min}, maksimal {max}'**
  String walletAmountHint(String min, String max);

  /// No description provided for @consentDetail.
  ///
  /// In id, this message translates to:
  /// **'Foto KTP dan selfie dipakai hanya untuk cek identitas dan umur 18+. NIK disimpan sebagai kode acak, dan foto dihapus setelah verifikasi selesai. Data profilmu dipakai untuk mencocokkan pekerjaan. Kamu bisa melihat, mengubah, atau menghapus datamu kapan saja di menu Data saya.'**
  String get consentDetail;

  /// No description provided for @consentAgree.
  ///
  /// In id, this message translates to:
  /// **'Saya setuju data saya diproses seperti di atas.'**
  String get consentAgree;

  /// No description provided for @reviewsShow.
  ///
  /// In id, this message translates to:
  /// **'Lihat ulasan'**
  String get reviewsShow;

  /// No description provided for @walletPayment.
  ///
  /// In id, this message translates to:
  /// **'Bayar upah'**
  String get walletPayment;

  /// No description provided for @reviewsOf.
  ///
  /// In id, this message translates to:
  /// **'Ulasan untuk {name}'**
  String reviewsOf(String name);

  /// No description provided for @payTitle.
  ///
  /// In id, this message translates to:
  /// **'Bayar upah'**
  String get payTitle;

  /// No description provided for @payButton.
  ///
  /// In id, this message translates to:
  /// **'Bayar upah'**
  String get payButton;

  /// No description provided for @payNeeded.
  ///
  /// In id, this message translates to:
  /// **'Semua pekerja sudah diterima. Bayar upah supaya pekerjaan bisa dimulai.'**
  String get payNeeded;

  /// No description provided for @payTotal.
  ///
  /// In id, this message translates to:
  /// **'Total upah'**
  String get payTotal;

  /// No description provided for @payChooseMethod.
  ///
  /// In id, this message translates to:
  /// **'Pilih cara bayar'**
  String get payChooseMethod;

  /// No description provided for @payOpenFailed.
  ///
  /// In id, this message translates to:
  /// **'Aplikasi pembayaran belum bisa dibuka. Pilih cara bayar lain.'**
  String get payOpenFailed;

  /// No description provided for @payClosePage.
  ///
  /// In id, this message translates to:
  /// **'Tutup halaman bayar'**
  String get payClosePage;

  /// No description provided for @payHow.
  ///
  /// In id, this message translates to:
  /// **'Pilih cara bayar: QRIS, dompet digital, transfer bank, atau minimarket.'**
  String get payHow;

  /// No description provided for @payOnce.
  ///
  /// In id, this message translates to:
  /// **'Link bayar hanya berlaku sekali. Kalau waktunya habis, lowongan dibatalkan.'**
  String get payOnce;

  /// No description provided for @payDoneButton.
  ///
  /// In id, this message translates to:
  /// **'Kelola pekerjaan'**
  String get payDoneButton;

  /// No description provided for @payPaidTitle.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran berhasil'**
  String get payPaidTitle;

  /// No description provided for @payPaidBody.
  ///
  /// In id, this message translates to:
  /// **'Upah disimpan aman sampai pekerjaan selesai. Pekerja sudah diberi tahu.'**
  String get payPaidBody;

  /// No description provided for @payExpiredTitle.
  ///
  /// In id, this message translates to:
  /// **'Waktu bayar habis'**
  String get payExpiredTitle;

  /// No description provided for @payExpiredBody.
  ///
  /// In id, this message translates to:
  /// **'Upah tidak dibayar dalam 60 menit, jadi lowongan dibatalkan dan pekerja diberi tahu.'**
  String get payExpiredBody;

  /// No description provided for @payWageSafe.
  ///
  /// In id, this message translates to:
  /// **'Upah sudah dibayar dan disimpan aman. Kamu bisa mulai bekerja.'**
  String get payWageSafe;

  /// No description provided for @notifTitle.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi'**
  String get notifTitle;

  /// No description provided for @notifEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada notifikasi.'**
  String get notifEmpty;

  /// No description provided for @notifChatMessage.
  ///
  /// In id, this message translates to:
  /// **'Ada pesan baru.'**
  String get notifChatMessage;

  /// No description provided for @notifOfferAccepted.
  ///
  /// In id, this message translates to:
  /// **'Tawaran upahmu diterima.'**
  String get notifOfferAccepted;

  /// No description provided for @notifOfferRejected.
  ///
  /// In id, this message translates to:
  /// **'Tawaran upahmu ditolak.'**
  String get notifOfferRejected;

  /// No description provided for @notifReviewReceived.
  ///
  /// In id, this message translates to:
  /// **'Kamu mendapat ulasan baru.'**
  String get notifReviewReceived;

  /// No description provided for @notifReportResolved.
  ///
  /// In id, this message translates to:
  /// **'Laporanmu sudah ditinjau admin.'**
  String get notifReportResolved;

  /// No description provided for @notifVerificationApproved.
  ///
  /// In id, this message translates to:
  /// **'KTP kamu sudah diverifikasi. Sekarang kamu bisa melamar dan memasang lowongan.'**
  String get notifVerificationApproved;

  /// No description provided for @notifVerificationRejected.
  ///
  /// In id, this message translates to:
  /// **'Verifikasi KTP kamu ditolak admin.'**
  String get notifVerificationRejected;

  /// No description provided for @adminTitle.
  ///
  /// In id, this message translates to:
  /// **'Admin'**
  String get adminTitle;

  /// No description provided for @adminTabVerify.
  ///
  /// In id, this message translates to:
  /// **'Verifikasi'**
  String get adminTabVerify;

  /// No description provided for @adminTabJobs.
  ///
  /// In id, this message translates to:
  /// **'Lowongan'**
  String get adminTabJobs;

  /// No description provided for @adminTabReports.
  ///
  /// In id, this message translates to:
  /// **'Laporan'**
  String get adminTabReports;

  /// No description provided for @adminTabClaims.
  ///
  /// In id, this message translates to:
  /// **'Sengketa'**
  String get adminTabClaims;

  /// No description provided for @adminTabMetrics.
  ///
  /// In id, this message translates to:
  /// **'Metrik'**
  String get adminTabMetrics;

  /// No description provided for @adminTabDashboard.
  ///
  /// In id, this message translates to:
  /// **'Dashboard'**
  String get adminTabDashboard;

  /// No description provided for @adminTabUsers.
  ///
  /// In id, this message translates to:
  /// **'Pengguna'**
  String get adminTabUsers;

  /// No description provided for @adminNeedsAction.
  ///
  /// In id, this message translates to:
  /// **'Perlu ditindak'**
  String get adminNeedsAction;

  /// No description provided for @adminOverview.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan'**
  String get adminOverview;

  /// No description provided for @adminMetricUsersTotal.
  ///
  /// In id, this message translates to:
  /// **'Semua pengguna'**
  String get adminMetricUsersTotal;

  /// No description provided for @adminMetricSuspended.
  ///
  /// In id, this message translates to:
  /// **'Akun ditangguhkan'**
  String get adminMetricSuspended;

  /// No description provided for @adminMetricOpen.
  ///
  /// In id, this message translates to:
  /// **'Lowongan dibuka'**
  String get adminMetricOpen;

  /// No description provided for @adminMetricWageTotal.
  ///
  /// In id, this message translates to:
  /// **'Upah dibayar lewat UpahGo'**
  String get adminMetricWageTotal;

  /// No description provided for @adminSearchUsers.
  ///
  /// In id, this message translates to:
  /// **'Cari nama atau kecamatan'**
  String get adminSearchUsers;

  /// No description provided for @adminUserLine.
  ///
  /// In id, this message translates to:
  /// **'{posted} lowongan • {applied} lamaran • {done} selesai'**
  String adminUserLine(int posted, int applied, int done);

  /// No description provided for @adminStatusSuspended.
  ///
  /// In id, this message translates to:
  /// **'Ditangguhkan'**
  String get adminStatusSuspended;

  /// No description provided for @adminStatusPending.
  ///
  /// In id, this message translates to:
  /// **'Perlu ditinjau'**
  String get adminStatusPending;

  /// No description provided for @adminStatusUnverified.
  ///
  /// In id, this message translates to:
  /// **'Belum verifikasi'**
  String get adminStatusUnverified;

  /// No description provided for @adminActivate.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan'**
  String get adminActivate;

  /// No description provided for @adminSuspendTitle.
  ///
  /// In id, this message translates to:
  /// **'Tangguhkan {name}?'**
  String adminSuspendTitle(String name);

  /// No description provided for @adminSuspendBody.
  ///
  /// In id, this message translates to:
  /// **'Akun ini tidak bisa posting, melamar, atau chat sampai diaktifkan lagi.'**
  String get adminSuspendBody;

  /// No description provided for @adminActivateTitle.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan {name}?'**
  String adminActivateTitle(String name);

  /// No description provided for @adminActivateBody.
  ///
  /// In id, this message translates to:
  /// **'Akun ini bisa dipakai lagi seperti biasa.'**
  String get adminActivateBody;

  /// No description provided for @adminEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada yang perlu ditinjau.'**
  String get adminEmpty;

  /// No description provided for @adminKtpPhoto.
  ///
  /// In id, this message translates to:
  /// **'Foto KTP'**
  String get adminKtpPhoto;

  /// No description provided for @adminSelfie.
  ///
  /// In id, this message translates to:
  /// **'Selfie'**
  String get adminSelfie;

  /// No description provided for @adminApprove.
  ///
  /// In id, this message translates to:
  /// **'Setujui'**
  String get adminApprove;

  /// No description provided for @adminReject.
  ///
  /// In id, this message translates to:
  /// **'Tolak'**
  String get adminReject;

  /// No description provided for @adminActionNone.
  ///
  /// In id, this message translates to:
  /// **'Abaikan'**
  String get adminActionNone;

  /// No description provided for @adminActionWarning.
  ///
  /// In id, this message translates to:
  /// **'Peringatan'**
  String get adminActionWarning;

  /// No description provided for @adminActionHide.
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan'**
  String get adminActionHide;

  /// No description provided for @adminActionSuspend.
  ///
  /// In id, this message translates to:
  /// **'Tangguhkan'**
  String get adminActionSuspend;

  /// No description provided for @adminActionBan.
  ///
  /// In id, this message translates to:
  /// **'Blokir'**
  String get adminActionBan;

  /// No description provided for @adminClaimForWorker.
  ///
  /// In id, this message translates to:
  /// **'Pekerja hadir (upah cair)'**
  String get adminClaimForWorker;

  /// No description provided for @adminClaimForEmployer.
  ///
  /// In id, this message translates to:
  /// **'Pekerja tidak hadir (upah kembali)'**
  String get adminClaimForEmployer;

  /// No description provided for @adminMetricUsers.
  ///
  /// In id, this message translates to:
  /// **'Pengguna terverifikasi'**
  String get adminMetricUsers;

  /// No description provided for @adminMetricPosted.
  ///
  /// In id, this message translates to:
  /// **'Lowongan diposting'**
  String get adminMetricPosted;

  /// No description provided for @adminMetricFilled.
  ///
  /// In id, this message translates to:
  /// **'Lowongan terisi'**
  String get adminMetricFilled;

  /// No description provided for @adminMetricGreenFilled.
  ///
  /// In id, this message translates to:
  /// **'Lowongan Hijau terisi'**
  String get adminMetricGreenFilled;

  /// No description provided for @adminMetricGreenWorkers.
  ///
  /// In id, this message translates to:
  /// **'Pekerja pernah kerja Hijau'**
  String get adminMetricGreenWorkers;

  /// No description provided for @adminMetricPaid.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran berhasil'**
  String get adminMetricPaid;

  /// No description provided for @adminMetricExpired.
  ///
  /// In id, this message translates to:
  /// **'QRIS kedaluwarsa'**
  String get adminMetricExpired;

  /// No description provided for @adminMetricClaims.
  ///
  /// In id, this message translates to:
  /// **'Klaim tidak hadir'**
  String get adminMetricClaims;

  /// No description provided for @adminMetricReports.
  ///
  /// In id, this message translates to:
  /// **'Laporan masuk'**
  String get adminMetricReports;

  /// No description provided for @adminMetricReports48h.
  ///
  /// In id, this message translates to:
  /// **'Laporan selesai dalam 48 jam'**
  String get adminMetricReports48h;

  /// No description provided for @adminMetricRating.
  ///
  /// In id, this message translates to:
  /// **'Rating rata-rata'**
  String get adminMetricRating;

  /// No description provided for @errApplyRestricted.
  ///
  /// In id, this message translates to:
  /// **'Kamu sementara tidak bisa melamar karena beberapa kali tidak hadir.'**
  String get errApplyRestricted;

  /// No description provided for @errNotAdmin.
  ///
  /// In id, this message translates to:
  /// **'Hanya admin yang bisa melakukan ini.'**
  String get errNotAdmin;

  /// No description provided for @errNotAwaitingPayment.
  ///
  /// In id, this message translates to:
  /// **'Lowongan ini belum atau tidak lagi menunggu pembayaran.'**
  String get errNotAwaitingPayment;

  /// No description provided for @payCountdown.
  ///
  /// In id, this message translates to:
  /// **'Sisa waktu {time}'**
  String payCountdown(String time);

  /// No description provided for @notifApplicationNew.
  ///
  /// In id, this message translates to:
  /// **'Pelamar baru di {title}.'**
  String notifApplicationNew(String title);

  /// No description provided for @notifApplicationAccepted.
  ///
  /// In id, this message translates to:
  /// **'Kamu diterima di {title}.'**
  String notifApplicationAccepted(String title);

  /// No description provided for @notifApplicationRejected.
  ///
  /// In id, this message translates to:
  /// **'Lamaranmu di {title} belum diterima.'**
  String notifApplicationRejected(String title);

  /// No description provided for @notifWageOffer.
  ///
  /// In id, this message translates to:
  /// **'Ada tawaran upah {amount}.'**
  String notifWageOffer(String amount);

  /// No description provided for @notifQrisReady.
  ///
  /// In id, this message translates to:
  /// **'Slot {title} sudah penuh. Bayar upah lewat QRIS.'**
  String notifQrisReady(String title);

  /// No description provided for @notifPaymentPaid.
  ///
  /// In id, this message translates to:
  /// **'Upah {title} sudah dibayar dan aman.'**
  String notifPaymentPaid(String title);

  /// No description provided for @notifJobCancelled.
  ///
  /// In id, this message translates to:
  /// **'Lowongan {title} dibatalkan.'**
  String notifJobCancelled(String title);

  /// No description provided for @notifWorkDone.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan {title} selesai. Jangan lupa beri ulasan.'**
  String notifWorkDone(String title);

  /// No description provided for @notifWageReleased.
  ///
  /// In id, this message translates to:
  /// **'Upah {amount} dari {title} masuk saldo.'**
  String notifWageReleased(String amount, String title);

  /// No description provided for @notifWageRefunded.
  ///
  /// In id, this message translates to:
  /// **'Uang {amount} dari {title} kembali ke saldo.'**
  String notifWageRefunded(String amount, String title);

  /// No description provided for @notifNoShowClaimed.
  ///
  /// In id, this message translates to:
  /// **'Pemberi kerja {title} bilang kamu tidak hadir. Bantah dalam 24 jam kalau kamu hadir.'**
  String notifNoShowClaimed(String title);

  /// No description provided for @notifReminder.
  ///
  /// In id, this message translates to:
  /// **'Tekan Pekerjaan Selesai untuk {title}. Upah otomatis cair dalam {hours} jam.'**
  String notifReminder(String title, int hours);

  /// No description provided for @adminBirthDate.
  ///
  /// In id, this message translates to:
  /// **'Lahir {date}'**
  String adminBirthDate(String date);

  /// No description provided for @adminReportLine.
  ///
  /// In id, this message translates to:
  /// **'{reporter} melaporkan {target}'**
  String adminReportLine(String reporter, String target);

  /// No description provided for @adminClaimLine.
  ///
  /// In id, this message translates to:
  /// **'{employer} bilang {worker} tidak hadir'**
  String adminClaimLine(String employer, String worker);

  /// No description provided for @mapTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih titik kerja'**
  String get mapTitle;

  /// No description provided for @mapHint.
  ///
  /// In id, this message translates to:
  /// **'Ketuk peta di lokasi kerja.'**
  String get mapHint;

  /// No description provided for @mapUse.
  ///
  /// In id, this message translates to:
  /// **'Pakai titik ini'**
  String get mapUse;

  /// No description provided for @mapPick.
  ///
  /// In id, this message translates to:
  /// **'Pilih di peta'**
  String get mapPick;

  /// No description provided for @mapUseCurrent.
  ///
  /// In id, this message translates to:
  /// **'Pilih lokasi saat ini'**
  String get mapUseCurrent;

  /// No description provided for @mapAttribution.
  ///
  /// In id, this message translates to:
  /// **'© OpenStreetMap contributors'**
  String get mapAttribution;

  /// No description provided for @chatWaiting.
  ///
  /// In id, this message translates to:
  /// **'Menunggu sinyal: \"{text}\"'**
  String chatWaiting(String text);

  /// No description provided for @inviteTitle.
  ///
  /// In id, this message translates to:
  /// **'Undangan kerja'**
  String get inviteTitle;

  /// No description provided for @inviteIntro.
  ///
  /// In id, this message translates to:
  /// **'Pemberi kerja mencari pekerja yang cocok denganmu. Kamu hanya ikut kalau menekan Terima.'**
  String get inviteIntro;

  /// No description provided for @inviteEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada undangan.'**
  String get inviteEmpty;

  /// No description provided for @inviteAccept.
  ///
  /// In id, this message translates to:
  /// **'Terima'**
  String get inviteAccept;

  /// No description provided for @inviteNegotiate.
  ///
  /// In id, this message translates to:
  /// **'Nego upah'**
  String get inviteNegotiate;

  /// No description provided for @inviteReject.
  ///
  /// In id, this message translates to:
  /// **'Tolak'**
  String get inviteReject;

  /// No description provided for @inviteRejectTitle.
  ///
  /// In id, this message translates to:
  /// **'Tolak undangan {title}?'**
  String inviteRejectTitle(String title);

  /// No description provided for @inviteRejectBody.
  ///
  /// In id, this message translates to:
  /// **'Undangan ini akan hilang dari daftar dan tidak bisa dibuka lagi.'**
  String get inviteRejectBody;

  /// No description provided for @inviteAcceptedMoved.
  ///
  /// In id, this message translates to:
  /// **'Undangan diterima. Pekerjaan ini sekarang ada di Lamaranku.'**
  String get inviteAcceptedMoved;

  /// No description provided for @inviteDetail.
  ///
  /// In id, this message translates to:
  /// **'Lihat detail'**
  String get inviteDetail;

  /// No description provided for @inviteStatusSent.
  ///
  /// In id, this message translates to:
  /// **'Terkirim'**
  String get inviteStatusSent;

  /// No description provided for @inviteStatusSeen.
  ///
  /// In id, this message translates to:
  /// **'Dilihat'**
  String get inviteStatusSeen;

  /// No description provided for @inviteStatusAccepted.
  ///
  /// In id, this message translates to:
  /// **'Diterima'**
  String get inviteStatusAccepted;

  /// No description provided for @inviteStatusRejected.
  ///
  /// In id, this message translates to:
  /// **'Ditolak'**
  String get inviteStatusRejected;

  /// No description provided for @inviteSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Cari pekerja otomatis'**
  String get inviteSectionTitle;

  /// No description provided for @inviteSectionIntro.
  ///
  /// In id, this message translates to:
  /// **'UpahGo mengundang pekerja yang paling cocok dan dekat, bertahap sampai slot penuh.'**
  String get inviteSectionIntro;

  /// No description provided for @inviteSectionOn.
  ///
  /// In id, this message translates to:
  /// **'Undangan sedang dikirim bertahap.'**
  String get inviteSectionOn;

  /// No description provided for @inviteStart.
  ///
  /// In id, this message translates to:
  /// **'Cari pekerja otomatis'**
  String get inviteStart;

  /// No description provided for @inviteNoneYet.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pekerja yang cocok. Undangan berikutnya dikirim otomatis.'**
  String get inviteNoneYet;

  /// No description provided for @inviteAcceptSetting.
  ///
  /// In id, this message translates to:
  /// **'Terima undangan kerja otomatis'**
  String get inviteAcceptSetting;

  /// No description provided for @inviteAcceptSettingHint.
  ///
  /// In id, this message translates to:
  /// **'Pemberi kerja bisa mengundangmu ke lowongan yang cocok.'**
  String get inviteAcceptSettingHint;

  /// No description provided for @postSubmitAndFind.
  ///
  /// In id, this message translates to:
  /// **'Posting dan cari pekerja'**
  String get postSubmitAndFind;

  /// No description provided for @wageBelow.
  ///
  /// In id, this message translates to:
  /// **'Di bawah kisaran'**
  String get wageBelow;

  /// No description provided for @wageFair.
  ///
  /// In id, this message translates to:
  /// **'Wajar'**
  String get wageFair;

  /// No description provided for @wageAbove.
  ///
  /// In id, this message translates to:
  /// **'Di atas kisaran'**
  String get wageAbove;

  /// No description provided for @cvAiButton.
  ///
  /// In id, this message translates to:
  /// **'Rapikan dengan AI'**
  String get cvAiButton;

  /// No description provided for @cvAiWorking.
  ///
  /// In id, this message translates to:
  /// **'AI sedang menyusun…'**
  String get cvAiWorking;

  /// No description provided for @cvAiLabel.
  ///
  /// In id, this message translates to:
  /// **'Disusun AI dari datamu. Periksa dan ubah kalau ada yang kurang pas.'**
  String get cvAiLabel;

  /// No description provided for @cvAiUnavailable.
  ///
  /// In id, this message translates to:
  /// **'AI sedang tidak tersedia. CV biasa tetap bisa dikirim.'**
  String get cvAiUnavailable;

  /// No description provided for @cvAiConsentTitle.
  ///
  /// In id, this message translates to:
  /// **'Boleh datamu diproses AI?'**
  String get cvAiConsentTitle;

  /// No description provided for @cvAiConsentBody.
  ///
  /// In id, this message translates to:
  /// **'Data profilmu dikirim ke layanan AI untuk menyusun teks. AI hanya memakai data yang kamu isi.'**
  String get cvAiConsentBody;

  /// No description provided for @portfolioTitle.
  ///
  /// In id, this message translates to:
  /// **'Portofolio'**
  String get portfolioTitle;

  /// No description provided for @portfolioVerified.
  ///
  /// In id, this message translates to:
  /// **'Terverifikasi UpahGo'**
  String get portfolioVerified;

  /// No description provided for @portfolioVerifiedNote.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan ini selesai lewat UpahGo, jadi isinya tidak bisa diubah. Kamu tetap bisa menambah foto.'**
  String get portfolioVerifiedNote;

  /// No description provided for @portfolioPdfFooter.
  ///
  /// In id, this message translates to:
  /// **'Dibuat dengan UpahGo'**
  String get portfolioPdfFooter;

  /// No description provided for @portfolioPdfFailed.
  ///
  /// In id, this message translates to:
  /// **'PDF belum berhasil dibuat. Coba lagi.'**
  String get portfolioPdfFailed;

  /// No description provided for @cvPdfButton.
  ///
  /// In id, this message translates to:
  /// **'Unduh CV (PDF)'**
  String get cvPdfButton;

  /// No description provided for @cvViewButton.
  ///
  /// In id, this message translates to:
  /// **'Lihat CV'**
  String get cvViewButton;

  /// No description provided for @cvPortfolioTitle.
  ///
  /// In id, this message translates to:
  /// **'Foto hasil kerja'**
  String get cvPortfolioTitle;

  /// No description provided for @cvDownload.
  ///
  /// In id, this message translates to:
  /// **'Unduh PDF'**
  String get cvDownload;

  /// No description provided for @cvAtsAbout.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan Profil'**
  String get cvAtsAbout;

  /// No description provided for @cvAtsSkills.
  ///
  /// In id, this message translates to:
  /// **'Keahlian'**
  String get cvAtsSkills;

  /// No description provided for @cvAtsExperience.
  ///
  /// In id, this message translates to:
  /// **'Pengalaman Kerja'**
  String get cvAtsExperience;

  /// No description provided for @cvAtsEducation.
  ///
  /// In id, this message translates to:
  /// **'Pendidikan Terakhir'**
  String get cvAtsEducation;

  /// No description provided for @cvAtsCertifications.
  ///
  /// In id, this message translates to:
  /// **'Sertifikasi'**
  String get cvAtsCertifications;

  /// No description provided for @adminNotAdmin.
  ///
  /// In id, this message translates to:
  /// **'Akun ini bukan akun admin. Masuk dengan nomor admin.'**
  String get adminNotAdmin;

  /// No description provided for @portfolioView.
  ///
  /// In id, this message translates to:
  /// **'Lihat'**
  String get portfolioView;

  /// No description provided for @portfolioPickHint.
  ///
  /// In id, this message translates to:
  /// **'Centang proyek yang mau dimasukkan ke portofolio, lalu lihat atau unduh PDF-nya.'**
  String get portfolioPickHint;

  /// No description provided for @portfolioPick.
  ///
  /// In id, this message translates to:
  /// **'Masukkan {title} ke PDF'**
  String portfolioPick(String title);

  /// No description provided for @portfolioAdd.
  ///
  /// In id, this message translates to:
  /// **'Tambah proyek'**
  String get portfolioAdd;

  /// No description provided for @portfolioEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada proyek. Tambahkan pekerjaan yang pernah kamu lakukan.'**
  String get portfolioEmpty;

  /// No description provided for @portfolioMaking.
  ///
  /// In id, this message translates to:
  /// **'Membuat PDF…'**
  String get portfolioMaking;

  /// No description provided for @portfolioAiUnavailable.
  ///
  /// In id, this message translates to:
  /// **'AI sedang tidak tersedia. Isi kolom di bawah secara manual.'**
  String get portfolioAiUnavailable;

  /// No description provided for @portfolioPhotoWarnTitle.
  ///
  /// In id, this message translates to:
  /// **'Sebelum menambah foto'**
  String get portfolioPhotoWarnTitle;

  /// No description provided for @portfolioPhotoWarnBody.
  ///
  /// In id, this message translates to:
  /// **'Jangan pakai foto yang menampilkan wajah orang lain, KTP, alamat, atau data pribadi lain.'**
  String get portfolioPhotoWarnBody;

  /// No description provided for @portfolioDelete.
  ///
  /// In id, this message translates to:
  /// **'Hapus proyek'**
  String get portfolioDelete;

  /// No description provided for @portfolioStory.
  ///
  /// In id, this message translates to:
  /// **'Ceritakan pekerjaan ini, lalu biarkan AI mengisi kolomnya. Atau isi langsung.'**
  String get portfolioStory;

  /// No description provided for @portfolioAiButton.
  ///
  /// In id, this message translates to:
  /// **'Isi dengan AI'**
  String get portfolioAiButton;

  /// No description provided for @portfolioFieldTitle.
  ///
  /// In id, this message translates to:
  /// **'Judul proyek'**
  String get portfolioFieldTitle;

  /// No description provided for @portfolioFieldMonths.
  ///
  /// In id, this message translates to:
  /// **'Lama kerja (bulan)'**
  String get portfolioFieldMonths;

  /// No description provided for @portfolioAddPhotos.
  ///
  /// In id, this message translates to:
  /// **'Tambah foto'**
  String get portfolioAddPhotos;

  /// No description provided for @portfolioFaceChecking.
  ///
  /// In id, this message translates to:
  /// **'Memeriksa foto…'**
  String get portfolioFaceChecking;

  /// No description provided for @portfolioFaceWarnTitle.
  ///
  /// In id, this message translates to:
  /// **'Foto ini menampilkan wajah'**
  String get portfolioFaceWarnTitle;

  /// No description provided for @portfolioFaceWarnBody.
  ///
  /// In id, this message translates to:
  /// **'Ada wajah di {count} foto. Pastikan itu wajahmu, bukan orang lain. Jangan unggah foto KTP, alamat, atau data pribadi.'**
  String portfolioFaceWarnBody(int count);

  /// No description provided for @portfolioFaceKeep.
  ///
  /// In id, this message translates to:
  /// **'Pakai tetap'**
  String get portfolioFaceKeep;

  /// No description provided for @portfolioFaceRemove.
  ///
  /// In id, this message translates to:
  /// **'Buang foto'**
  String get portfolioFaceRemove;

  /// No description provided for @portfolioSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan proyek'**
  String get portfolioSave;

  /// No description provided for @inviteAcceptTitle.
  ///
  /// In id, this message translates to:
  /// **'Terima undangan {title}?'**
  String inviteAcceptTitle(String title);

  /// No description provided for @inviteAcceptBody.
  ///
  /// In id, this message translates to:
  /// **'Kamu langsung masuk ke lowongan ini dengan upah {amount} per orang.'**
  String inviteAcceptBody(String amount);

  /// No description provided for @inviteWave.
  ///
  /// In id, this message translates to:
  /// **'Gelombang {wave}'**
  String inviteWave(int wave);

  /// No description provided for @wageRangeHint.
  ///
  /// In id, this message translates to:
  /// **'Kisaran wajar per hari di sini {low}–{high} (median {median}), dari {count} pekerjaan selesai.'**
  String wageRangeHint(String low, String high, String median, int count);

  /// No description provided for @wageBasis.
  ///
  /// In id, this message translates to:
  /// **'Kisaran per hari {low}–{high}, dari {count} pekerjaan selesai di wilayah ini.'**
  String wageBasis(String low, String high, int count);

  /// No description provided for @portfolioPhotos.
  ///
  /// In id, this message translates to:
  /// **'{count} foto'**
  String portfolioPhotos(int count);

  /// No description provided for @portfolioMakePdf.
  ///
  /// In id, this message translates to:
  /// **'Unduh PDF ({count})'**
  String portfolioMakePdf(int count);

  /// No description provided for @portfolioRole.
  ///
  /// In id, this message translates to:
  /// **'Peran: {role}.'**
  String portfolioRole(String role);

  /// No description provided for @notifInvitation.
  ///
  /// In id, this message translates to:
  /// **'Kamu diundang ke {title} ({amount}).'**
  String notifInvitation(String title, String amount);

  /// No description provided for @notifJobMatch.
  ///
  /// In id, this message translates to:
  /// **'Lowongan baru yang sangat cocok: {title}.'**
  String notifJobMatch(String title);

  /// No description provided for @selfieStepLook.
  ///
  /// In id, this message translates to:
  /// **'Langkah 1 dari 2: tatap kamera, mata terbuka.'**
  String get selfieStepLook;

  /// No description provided for @selfieStepSmile.
  ///
  /// In id, this message translates to:
  /// **'Langkah 2 dari 2: foto lagi sambil tersenyum.'**
  String get selfieStepSmile;

  /// No description provided for @selfieTakeLook.
  ///
  /// In id, this message translates to:
  /// **'Foto wajah'**
  String get selfieTakeLook;

  /// No description provided for @selfieTakeSmile.
  ///
  /// In id, this message translates to:
  /// **'Foto sambil senyum & kirim'**
  String get selfieTakeSmile;

  /// No description provided for @selfieRestart.
  ///
  /// In id, this message translates to:
  /// **'Ulangi dari awal'**
  String get selfieRestart;

  /// No description provided for @selfieNoFace.
  ///
  /// In id, this message translates to:
  /// **'Wajah tidak terlihat. Cari tempat terang, lalu coba lagi.'**
  String get selfieNoFace;

  /// No description provided for @selfieManyFaces.
  ///
  /// In id, this message translates to:
  /// **'Ada lebih dari satu wajah. Foto sendirian saja.'**
  String get selfieManyFaces;

  /// No description provided for @selfieEyesClosed.
  ///
  /// In id, this message translates to:
  /// **'Mata terlihat tertutup. Buka mata, lalu coba lagi.'**
  String get selfieEyesClosed;

  /// No description provided for @selfieNoSmile.
  ///
  /// In id, this message translates to:
  /// **'Senyum belum terlihat. Coba lagi sambil tersenyum lebar.'**
  String get selfieNoSmile;

  /// No description provided for @selfieCheckFailed.
  ///
  /// In id, this message translates to:
  /// **'Wajah belum bisa diperiksa. Coba lagi.'**
  String get selfieCheckFailed;

  /// No description provided for @ktpNoFace.
  ///
  /// In id, this message translates to:
  /// **'Foto wajah di KTP tidak terlihat. Foto ulang KTP-mu.'**
  String get ktpNoFace;

  /// No description provided for @ktpRetake.
  ///
  /// In id, this message translates to:
  /// **'Foto ulang KTP'**
  String get ktpRetake;

  /// No description provided for @voiceRecord.
  ///
  /// In id, this message translates to:
  /// **'Kirim pesan suara'**
  String get voiceRecord;

  /// No description provided for @voiceRecording.
  ///
  /// In id, this message translates to:
  /// **'Merekam…'**
  String get voiceRecording;

  /// No description provided for @voiceMicDenied.
  ///
  /// In id, this message translates to:
  /// **'Izin mikrofon ditolak. Aktifkan di pengaturan HP.'**
  String get voiceMicDenied;

  /// No description provided for @voiceMessage.
  ///
  /// In id, this message translates to:
  /// **'Pesan suara'**
  String get voiceMessage;

  /// No description provided for @voicePlay.
  ///
  /// In id, this message translates to:
  /// **'Putar pesan suara'**
  String get voicePlay;

  /// No description provided for @voicePause.
  ///
  /// In id, this message translates to:
  /// **'Jeda'**
  String get voicePause;

  /// No description provided for @voiceUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Pesan suara belum bisa diputar. Coba lagi.'**
  String get voiceUnavailable;

  /// No description provided for @liveTitle.
  ///
  /// In id, this message translates to:
  /// **'Ngobrol dengan AI'**
  String get liveTitle;

  /// No description provided for @liveListening.
  ///
  /// In id, this message translates to:
  /// **'Mendengarkan…'**
  String get liveListening;

  /// No description provided for @liveAiSpeaking.
  ///
  /// In id, this message translates to:
  /// **'AI bicara…'**
  String get liveAiSpeaking;

  /// No description provided for @liveConnecting.
  ///
  /// In id, this message translates to:
  /// **'Menyambungkan…'**
  String get liveConnecting;

  /// No description provided for @liveDone.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get liveDone;

  /// No description provided for @liveTypeInstead.
  ///
  /// In id, this message translates to:
  /// **'Ketik saja'**
  String get liveTypeInstead;

  /// No description provided for @liveUseHeard.
  ///
  /// In id, this message translates to:
  /// **'Pakai yang sudah terdengar'**
  String get liveUseHeard;

  /// No description provided for @liveNothingHeard.
  ///
  /// In id, this message translates to:
  /// **'Belum ada yang terdengar. Coba bicara lagi.'**
  String get liveNothingHeard;

  /// No description provided for @liveUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Ngobrol suara sedang tidak bisa. Coba lagi atau ketik saja.'**
  String get liveUnavailable;

  /// No description provided for @liveMicDenied.
  ///
  /// In id, this message translates to:
  /// **'Izinkan mikrofon untuk ngobrol, atau ketik saja.'**
  String get liveMicDenied;

  /// No description provided for @liveDailyLimit.
  ///
  /// In id, this message translates to:
  /// **'Batas ngobrol hari ini habis. Ketik saja, ya.'**
  String get liveDailyLimit;

  /// No description provided for @liveStart.
  ///
  /// In id, this message translates to:
  /// **'Ngobrol dengan AI'**
  String get liveStart;

  /// No description provided for @liveVoiceConsentBody.
  ///
  /// In id, this message translates to:
  /// **'Suaramu dikirim ke Google Gemini supaya AI bisa paham. UpahGo tidak menyimpan rekaman suaramu. Google dapat memakai data ini sesuai ketentuannya.'**
  String get liveVoiceConsentBody;

  /// No description provided for @liveYouSaid.
  ///
  /// In id, this message translates to:
  /// **'Kamu: {text}'**
  String liveYouSaid(String text);

  /// No description provided for @fieldWorkMode.
  ///
  /// In id, this message translates to:
  /// **'Cara kerja'**
  String get fieldWorkMode;

  /// No description provided for @workModeOnsite.
  ///
  /// In id, this message translates to:
  /// **'Di lokasi'**
  String get workModeOnsite;

  /// No description provided for @workModeOnline.
  ///
  /// In id, this message translates to:
  /// **'Online'**
  String get workModeOnline;

  /// No description provided for @workModeHybrid.
  ///
  /// In id, this message translates to:
  /// **'Hybrid'**
  String get workModeHybrid;

  /// No description provided for @workModeOnlineNote.
  ///
  /// In id, this message translates to:
  /// **'Kerja online: cukup isi kecamatan atau kota.'**
  String get workModeOnlineNote;

  /// No description provided for @jobPhotoAdd.
  ///
  /// In id, this message translates to:
  /// **'Tambah foto (tidak wajib)'**
  String get jobPhotoAdd;

  /// No description provided for @jobPhotoChange.
  ///
  /// In id, this message translates to:
  /// **'Ganti foto'**
  String get jobPhotoChange;

  /// No description provided for @jobPhotoRemove.
  ///
  /// In id, this message translates to:
  /// **'Hapus foto'**
  String get jobPhotoRemove;

  /// No description provided for @jobPhotoNote.
  ///
  /// In id, this message translates to:
  /// **'Foto tempat atau alat kerja. Jangan foto wajah orang atau nomor rumah.'**
  String get jobPhotoNote;

  /// No description provided for @jobPhotoFailed.
  ///
  /// In id, this message translates to:
  /// **'Foto belum terkirim. Coba lagi atau hapus fotonya.'**
  String get jobPhotoFailed;

  /// No description provided for @jobPhotoLabel.
  ///
  /// In id, this message translates to:
  /// **'Foto pekerjaan'**
  String get jobPhotoLabel;

  /// No description provided for @jobPhotoRemoveOne.
  ///
  /// In id, this message translates to:
  /// **'Hapus foto ini'**
  String get jobPhotoRemoveOne;

  /// No description provided for @jobPhotoCount.
  ///
  /// In id, this message translates to:
  /// **'{current}/{total}'**
  String jobPhotoCount(int current, int total);

  /// No description provided for @commonBack.
  ///
  /// In id, this message translates to:
  /// **'Kembali'**
  String get commonBack;

  /// No description provided for @jobShare.
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get jobShare;

  /// No description provided for @jobShareText.
  ///
  /// In id, this message translates to:
  /// **'Lowongan di UpahGo: {title}\nUpah {wage}\n{place} · {dates}\nCari \"{title}\" di aplikasi UpahGo.'**
  String jobShareText(String title, String wage, String place, String dates);

  /// No description provided for @brandName.
  ///
  /// In id, this message translates to:
  /// **'UpahGo'**
  String get brandName;

  /// No description provided for @homeSearchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari Pekerjaan'**
  String get homeSearchHint;

  /// No description provided for @matchExperienceTag.
  ///
  /// In id, this message translates to:
  /// **'Sesuai pengalamanmu'**
  String get matchExperienceTag;

  /// No description provided for @matchSkillTag.
  ///
  /// In id, this message translates to:
  /// **'Sesuai keahlianmu'**
  String get matchSkillTag;

  /// No description provided for @jobMore.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get jobMore;

  /// No description provided for @reportThisJob.
  ///
  /// In id, this message translates to:
  /// **'Laporkan lowongan ini'**
  String get reportThisJob;

  /// No description provided for @helpNeed.
  ///
  /// In id, this message translates to:
  /// **'Butuh bantuan?'**
  String get helpNeed;

  /// No description provided for @helpTitle.
  ///
  /// In id, this message translates to:
  /// **'Bantuan'**
  String get helpTitle;

  /// No description provided for @helpNoFee.
  ///
  /// In id, this message translates to:
  /// **'Lowongan asli tidak pernah minta uang dari pelamar. Kalau diminta bayar, laporkan.'**
  String get helpNoFee;

  /// No description provided for @helpChat.
  ///
  /// In id, this message translates to:
  /// **'Bicara dengan pemberi kerja lewat Chat di aplikasi. Nomor HP tidak pernah dibagikan.'**
  String get helpChat;

  /// No description provided for @helpWage.
  ///
  /// In id, this message translates to:
  /// **'Upah dibayar ke UpahGo dulu, lalu dicairkan ke kamu setelah kerja selesai.'**
  String get helpWage;

  /// No description provided for @posterViewProfile.
  ///
  /// In id, this message translates to:
  /// **'Lihat profil'**
  String get posterViewProfile;

  /// No description provided for @posterRatingLabel.
  ///
  /// In id, this message translates to:
  /// **'Penilaian'**
  String get posterRatingLabel;

  /// No description provided for @posterJobsLabel.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan diposting'**
  String get posterJobsLabel;

  /// No description provided for @posterReviews.
  ///
  /// In id, this message translates to:
  /// **'Ulasan'**
  String get posterReviews;

  /// No description provided for @posterProfileTitle.
  ///
  /// In id, this message translates to:
  /// **'Profil {name}'**
  String posterProfileTitle(String name);

  /// No description provided for @activeNow.
  ///
  /// In id, this message translates to:
  /// **'Aktif baru saja'**
  String get activeNow;

  /// No description provided for @posterNoRating.
  ///
  /// In id, this message translates to:
  /// **'-'**
  String get posterNoRating;

  /// No description provided for @activeMinutes.
  ///
  /// In id, this message translates to:
  /// **'Aktif {n} menit yang lalu'**
  String activeMinutes(int n);

  /// No description provided for @activeHours.
  ///
  /// In id, this message translates to:
  /// **'Aktif {n} jam yang lalu'**
  String activeHours(int n);

  /// No description provided for @activeDays.
  ///
  /// In id, this message translates to:
  /// **'Aktif {n} hari yang lalu'**
  String activeDays(int n);

  /// No description provided for @posterRating.
  ///
  /// In id, this message translates to:
  /// **'{rating}/5'**
  String posterRating(String rating);

  /// No description provided for @suggestTitle.
  ///
  /// In id, this message translates to:
  /// **'Pekerja paling cocok'**
  String get suggestTitle;

  /// No description provided for @suggestIntro.
  ///
  /// In id, this message translates to:
  /// **'Diurutkan dari CV dan portofolio yang paling sesuai. Undangan dikirim otomatis ke yang teratas. Pekerja tetap memilih Terima atau Tolak.'**
  String get suggestIntro;

  /// No description provided for @suggestEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pekerja yang cocok di sekitar lokasi. UpahGo terus mencari dan mengundang otomatis.'**
  String get suggestEmpty;

  /// No description provided for @suggestInvite.
  ///
  /// In id, this message translates to:
  /// **'Undang'**
  String get suggestInvite;

  /// No description provided for @suggestInvited.
  ///
  /// In id, this message translates to:
  /// **'Diundang'**
  String get suggestInvited;

  /// No description provided for @suggestHeld.
  ///
  /// In id, this message translates to:
  /// **'Lowongan sedang dicek admin. Undangan dikirim setelah disetujui.'**
  String get suggestHeld;

  /// No description provided for @suggestDone.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get suggestDone;

  /// No description provided for @suggestScore.
  ///
  /// In id, this message translates to:
  /// **'Skor {score}'**
  String suggestScore(int score);

  /// No description provided for @suggestExperience.
  ///
  /// In id, this message translates to:
  /// **'Pengalaman: {titles}'**
  String suggestExperience(String titles);

  /// No description provided for @errInviteLimit.
  ///
  /// In id, this message translates to:
  /// **'Pekerja ini sudah menerima banyak undangan hari ini.'**
  String get errInviteLimit;

  /// No description provided for @portfolioFieldStart.
  ///
  /// In id, this message translates to:
  /// **'Mulai'**
  String get portfolioFieldStart;

  /// No description provided for @portfolioFieldEnd.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get portfolioFieldEnd;

  /// No description provided for @portfolioPickMonth.
  ///
  /// In id, this message translates to:
  /// **'Pilih bulan'**
  String get portfolioPickMonth;

  /// No description provided for @portfolioPresent.
  ///
  /// In id, this message translates to:
  /// **'sekarang'**
  String get portfolioPresent;

  /// No description provided for @portfolioDatesWrong.
  ///
  /// In id, this message translates to:
  /// **'Bulan selesai tidak boleh sebelum bulan mulai.'**
  String get portfolioDatesWrong;

  /// No description provided for @portfolioClearDate.
  ///
  /// In id, this message translates to:
  /// **'Hapus tanggal'**
  String get portfolioClearDate;

  /// No description provided for @portfolioPdfExperiences.
  ///
  /// In id, this message translates to:
  /// **'Pengalaman kerja'**
  String get portfolioPdfExperiences;

  /// No description provided for @portfolioPdfAbout.
  ///
  /// In id, this message translates to:
  /// **'Tentang saya'**
  String get portfolioPdfAbout;

  /// No description provided for @portfolioPdfRating.
  ///
  /// In id, this message translates to:
  /// **'Rating {rating} dari {count} ulasan'**
  String portfolioPdfRating(String rating, int count);

  /// No description provided for @portfolioPdfDone.
  ///
  /// In id, this message translates to:
  /// **'{count} pekerjaan selesai di UpahGo'**
  String portfolioPdfDone(int count);

  /// No description provided for @filterCategory.
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get filterCategory;

  /// No description provided for @filterAllCategories.
  ///
  /// In id, this message translates to:
  /// **'Semua kategori'**
  String get filterAllCategories;

  /// No description provided for @greenJobLabel.
  ///
  /// In id, this message translates to:
  /// **'Pekerjaan Hijau'**
  String get greenJobLabel;

  /// No description provided for @filterJobType.
  ///
  /// In id, this message translates to:
  /// **'Jenis'**
  String get filterJobType;

  /// No description provided for @filterAllJobTypes.
  ///
  /// In id, this message translates to:
  /// **'Semua jenis'**
  String get filterAllJobTypes;

  /// No description provided for @radiusShort.
  ///
  /// In id, this message translates to:
  /// **'{km} km'**
  String radiusShort(int km);

  /// No description provided for @homeJobCount.
  ///
  /// In id, this message translates to:
  /// **'{count} lowongan'**
  String homeJobCount(int count);

  /// No description provided for @homeFitFirst.
  ///
  /// In id, this message translates to:
  /// **'Yang cocok dengan profilmu ada paling atas'**
  String get homeFitFirst;

  /// No description provided for @workFilterTooltip.
  ///
  /// In id, this message translates to:
  /// **'Saring menurut status'**
  String get workFilterTooltip;

  /// No description provided for @workNewApplicantsDot.
  ///
  /// In id, this message translates to:
  /// **'Ada pelamar baru'**
  String get workNewApplicantsDot;

  /// No description provided for @workInvitesWaiting.
  ///
  /// In id, this message translates to:
  /// **'Undangan, {count} menunggu jawaban'**
  String workInvitesWaiting(int count);

  /// No description provided for @workNewApplicants.
  ///
  /// In id, this message translates to:
  /// **'{count} pelamar baru'**
  String workNewApplicants(int count);

  /// No description provided for @profileSectionAccount.
  ///
  /// In id, this message translates to:
  /// **'Akun'**
  String get profileSectionAccount;

  /// No description provided for @profileSectionWork.
  ///
  /// In id, this message translates to:
  /// **'Preferensi kerja'**
  String get profileSectionWork;

  /// No description provided for @profileSectionOther.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get profileSectionOther;

  /// No description provided for @myDataHint.
  ///
  /// In id, this message translates to:
  /// **'Lihat dan ubah profilmu'**
  String get myDataHint;

  /// No description provided for @portfolioUse.
  ///
  /// In id, this message translates to:
  /// **'Lihat / Unduh ({count})'**
  String portfolioUse(int count);

  /// No description provided for @portfolioViewHint.
  ///
  /// In id, this message translates to:
  /// **'Buka portofolio di aplikasi'**
  String get portfolioViewHint;

  /// No description provided for @portfolioDownloadHint.
  ///
  /// In id, this message translates to:
  /// **'Simpan ke HP atau kirim lewat WhatsApp'**
  String get portfolioDownloadHint;

  /// No description provided for @suggestAllInvited.
  ///
  /// In id, this message translates to:
  /// **'Semua pekerja yang cocok sudah diundang. Yang menerima akan muncul di daftar pelamar.'**
  String get suggestAllInvited;

  /// No description provided for @suggestSent.
  ///
  /// In id, this message translates to:
  /// **'Undangan terkirim ke {name}'**
  String suggestSent(String name);

  /// No description provided for @inviteSentCount.
  ///
  /// In id, this message translates to:
  /// **'Undangan sudah terkirim. {count} pekerja belum menjawab.'**
  String inviteSentCount(int count);

  /// No description provided for @chatRoleEmployer.
  ///
  /// In id, this message translates to:
  /// **'Lowonganmu'**
  String get chatRoleEmployer;

  /// No description provided for @chatRoleWorker.
  ///
  /// In id, this message translates to:
  /// **'Lamaranmu'**
  String get chatRoleWorker;

  /// No description provided for @chatPickJob.
  ///
  /// In id, this message translates to:
  /// **'Chat dengan {name}'**
  String chatPickJob(String name);

  /// No description provided for @chatJobsCount.
  ///
  /// In id, this message translates to:
  /// **'{count} pekerjaan, ketuk untuk memilih'**
  String chatJobsCount(int count);

  /// No description provided for @withdrawConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Batalkan lamaran?'**
  String get withdrawConfirmTitle;

  /// No description provided for @withdrawConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Lamaranmu untuk \"{job}\" akan dibatalkan dan pemberi kerja tidak bisa memilihmu lagi.'**
  String withdrawConfirmBody(String job);

  /// No description provided for @withdrawKeep.
  ///
  /// In id, this message translates to:
  /// **'Tidak jadi'**
  String get withdrawKeep;

  /// No description provided for @applicantsSlots.
  ///
  /// In id, this message translates to:
  /// **'{count} pelamar · {filled}/{total} diterima'**
  String applicantsSlots(int count, int filled, int total);

  /// No description provided for @orderTooltip.
  ///
  /// In id, this message translates to:
  /// **'Urutkan pelamar'**
  String get orderTooltip;

  /// No description provided for @payTotalButton.
  ///
  /// In id, this message translates to:
  /// **'Bayar {amount}'**
  String payTotalButton(String amount);

  /// No description provided for @cvAiShort.
  ///
  /// In id, this message translates to:
  /// **'Rapikan AI'**
  String get cvAiShort;

  /// No description provided for @cvSummaryHint.
  ///
  /// In id, this message translates to:
  /// **'Ceritakan singkat tentang dirimu'**
  String get cvSummaryHint;

  /// No description provided for @cvEducationSection.
  ///
  /// In id, this message translates to:
  /// **'Pendidikan & sertifikat'**
  String get cvEducationSection;

  /// No description provided for @cvForJob.
  ///
  /// In id, this message translates to:
  /// **'Untuk lowongan: {job}'**
  String cvForJob(String job);

  /// No description provided for @perWorkerShort.
  ///
  /// In id, this message translates to:
  /// **' /orang'**
  String get perWorkerShort;

  /// No description provided for @homeJobsTitle.
  ///
  /// In id, this message translates to:
  /// **'Lowongan'**
  String get homeJobsTitle;

  /// No description provided for @filterAllStatus.
  ///
  /// In id, this message translates to:
  /// **'Semua status'**
  String get filterAllStatus;

  /// No description provided for @workAppliedCount.
  ///
  /// In id, this message translates to:
  /// **'{count} lamaran'**
  String workAppliedCount(int count);

  /// No description provided for @workPostedCount.
  ///
  /// In id, this message translates to:
  /// **'{count} lowongan'**
  String workPostedCount(int count);

  /// No description provided for @profileStatRating.
  ///
  /// In id, this message translates to:
  /// **'Rating'**
  String get profileStatRating;

  /// No description provided for @profileStatReviews.
  ///
  /// In id, this message translates to:
  /// **'Ulasan'**
  String get profileStatReviews;

  /// No description provided for @profileStatDone.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get profileStatDone;

  /// No description provided for @walletHistoryShort.
  ///
  /// In id, this message translates to:
  /// **'Riwayat'**
  String get walletHistoryShort;

  /// No description provided for @reviewHiddenUntil.
  ///
  /// In id, this message translates to:
  /// **'Belum terlihat orang lain sampai dia menilai balik, paling lambat {date}'**
  String reviewHiddenUntil(String date);

  /// No description provided for @reviewsCount.
  ///
  /// In id, this message translates to:
  /// **'{count} ulasan'**
  String reviewsCount(int count);

  /// No description provided for @reviewsForMe.
  ///
  /// In id, this message translates to:
  /// **'Untukku'**
  String get reviewsForMe;

  /// No description provided for @reviewsByMe.
  ///
  /// In id, this message translates to:
  /// **'Dariku'**
  String get reviewsByMe;

  /// No description provided for @reviewsByMeEmpty.
  ///
  /// In id, this message translates to:
  /// **'Kamu belum menulis ulasan.'**
  String get reviewsByMeEmpty;

  /// No description provided for @homeHello.
  ///
  /// In id, this message translates to:
  /// **'Halo!'**
  String get homeHello;

  /// No description provided for @homeHelloName.
  ///
  /// In id, this message translates to:
  /// **'Halo, {name}'**
  String homeHelloName(String name);

  /// No description provided for @homeGreetingSub.
  ///
  /// In id, this message translates to:
  /// **'Cari kerja dekat rumahmu'**
  String get homeGreetingSub;

  /// No description provided for @homePostedShort.
  ///
  /// In id, this message translates to:
  /// **'Lowongan'**
  String get homePostedShort;

  /// No description provided for @chatNoMessagesYet.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pesan'**
  String get chatNoMessagesYet;

  /// No description provided for @chatVoicePreview.
  ///
  /// In id, this message translates to:
  /// **'Pesan suara'**
  String get chatVoicePreview;

  /// No description provided for @chatOfferPreview.
  ///
  /// In id, this message translates to:
  /// **'Tawaran upah {amount}'**
  String chatOfferPreview(String amount);

  /// No description provided for @chatYou.
  ///
  /// In id, this message translates to:
  /// **'Kamu: {text}'**
  String chatYou(String text);

  /// No description provided for @myDataAboutSection.
  ///
  /// In id, this message translates to:
  /// **'Tentang aku'**
  String get myDataAboutSection;

  /// No description provided for @myDataWorkSection.
  ///
  /// In id, this message translates to:
  /// **'Keahlian dan pengalaman'**
  String get myDataWorkSection;

  /// No description provided for @adminTabActivity.
  ///
  /// In id, this message translates to:
  /// **'Aktivitas'**
  String get adminTabActivity;

  /// No description provided for @adminTabAllJobs.
  ///
  /// In id, this message translates to:
  /// **'Semua lowongan'**
  String get adminTabAllJobs;

  /// No description provided for @adminTabChats.
  ///
  /// In id, this message translates to:
  /// **'Chat'**
  String get adminTabChats;

  /// No description provided for @adminTabMoney.
  ///
  /// In id, this message translates to:
  /// **'Transaksi'**
  String get adminTabMoney;

  /// No description provided for @adminTabReviews.
  ///
  /// In id, this message translates to:
  /// **'Ulasan'**
  String get adminTabReviews;

  /// No description provided for @adminTabModeration.
  ///
  /// In id, this message translates to:
  /// **'Moderasi'**
  String get adminTabModeration;

  /// No description provided for @adminGroupMonitor.
  ///
  /// In id, this message translates to:
  /// **'Pantau'**
  String get adminGroupMonitor;

  /// No description provided for @adminGroupAction.
  ///
  /// In id, this message translates to:
  /// **'Tindak lanjut'**
  String get adminGroupAction;

  /// No description provided for @adminSearchJobs.
  ///
  /// In id, this message translates to:
  /// **'Cari judul, pemberi kerja, atau wilayah'**
  String get adminSearchJobs;

  /// No description provided for @adminNothingYet.
  ///
  /// In id, this message translates to:
  /// **'Belum ada data.'**
  String get adminNothingYet;

  /// No description provided for @adminActUserJoined.
  ///
  /// In id, this message translates to:
  /// **'{name} mendaftar'**
  String adminActUserJoined(String name);

  /// No description provided for @adminActJobPosted.
  ///
  /// In id, this message translates to:
  /// **'{name} memasang lowongan'**
  String adminActJobPosted(String name);

  /// No description provided for @adminActApplication.
  ///
  /// In id, this message translates to:
  /// **'{name} melamar'**
  String adminActApplication(String name);

  /// No description provided for @adminActPaymentPaid.
  ///
  /// In id, this message translates to:
  /// **'{name} membayar upah'**
  String adminActPaymentPaid(String name);

  /// No description provided for @adminActWorkDone.
  ///
  /// In id, this message translates to:
  /// **'{name} menyelesaikan pekerjaan'**
  String adminActWorkDone(String name);

  /// No description provided for @adminActReview.
  ///
  /// In id, this message translates to:
  /// **'{name} memberi ulasan'**
  String adminActReview(String name);

  /// No description provided for @adminActReport.
  ///
  /// In id, this message translates to:
  /// **'{name} membuat laporan'**
  String adminActReport(String name);

  /// No description provided for @adminActPayout.
  ///
  /// In id, this message translates to:
  /// **'{name} menarik saldo'**
  String adminActPayout(String name);

  /// No description provided for @adminJobPoster.
  ///
  /// In id, this message translates to:
  /// **'Oleh {name}'**
  String adminJobPoster(String name);

  /// No description provided for @adminJobApplicants.
  ///
  /// In id, this message translates to:
  /// **'{applicants} pelamar, {accepted}/{needed} diterima'**
  String adminJobApplicants(int applicants, int accepted, int needed);

  /// No description provided for @adminJobPayment.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran'**
  String get adminJobPayment;

  /// No description provided for @adminJobNoPayment.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pembayaran'**
  String get adminJobNoPayment;

  /// No description provided for @adminJobApplicantsTitle.
  ///
  /// In id, this message translates to:
  /// **'Pelamar'**
  String get adminJobApplicantsTitle;

  /// No description provided for @adminJobChatsTitle.
  ///
  /// In id, this message translates to:
  /// **'Chat'**
  String get adminJobChatsTitle;

  /// No description provided for @adminPaymentPending.
  ///
  /// In id, this message translates to:
  /// **'Menunggu'**
  String get adminPaymentPending;

  /// No description provided for @adminPaymentPaid.
  ///
  /// In id, this message translates to:
  /// **'Lunas'**
  String get adminPaymentPaid;

  /// No description provided for @adminPaymentExpired.
  ///
  /// In id, this message translates to:
  /// **'Kedaluwarsa'**
  String get adminPaymentExpired;

  /// No description provided for @adminPaymentRefunded.
  ///
  /// In id, this message translates to:
  /// **'Dikembalikan'**
  String get adminPaymentRefunded;

  /// No description provided for @adminAppSubmitted.
  ///
  /// In id, this message translates to:
  /// **'Melamar'**
  String get adminAppSubmitted;

  /// No description provided for @adminAppAccepted.
  ///
  /// In id, this message translates to:
  /// **'Diterima'**
  String get adminAppAccepted;

  /// No description provided for @adminAppRejected.
  ///
  /// In id, this message translates to:
  /// **'Ditolak'**
  String get adminAppRejected;

  /// No description provided for @adminAppWithdrawn.
  ///
  /// In id, this message translates to:
  /// **'Dibatalkan'**
  String get adminAppWithdrawn;

  /// No description provided for @adminChatBetween.
  ///
  /// In id, this message translates to:
  /// **'{employer} dan {worker}'**
  String adminChatBetween(String employer, String worker);

  /// No description provided for @adminChatCount.
  ///
  /// In id, this message translates to:
  /// **'{count} pesan'**
  String adminChatCount(int count);

  /// No description provided for @adminChatOffer.
  ///
  /// In id, this message translates to:
  /// **'Nego upah {amount}'**
  String adminChatOffer(String amount);

  /// No description provided for @adminMoneyPayment.
  ///
  /// In id, this message translates to:
  /// **'Bayar QRIS'**
  String get adminMoneyPayment;

  /// No description provided for @adminReviewFor.
  ///
  /// In id, this message translates to:
  /// **'{from} untuk {to}'**
  String adminReviewFor(String from, String to);

  /// No description provided for @adminReviewHidden.
  ///
  /// In id, this message translates to:
  /// **'Belum tampil'**
  String get adminReviewHidden;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
