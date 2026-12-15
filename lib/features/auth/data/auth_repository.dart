import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Why a sign-in step failed, in terms the UI can explain.
enum AuthFailure { cancelled, invalidCode, tooManyAttempts, network, unknown }

class AuthFailureException implements Exception {
  const AuthFailureException(this.failure);
  final AuthFailure failure;

  @override
  String toString() => 'AuthFailureException($failure)';
}

/// Sign-in with phone OTP or Google (PRD 7.1). Widgets never touch Supabase
/// directly; they go through this.
abstract class AuthRepository {
  /// Emits the current user right away, then on every change.
  Stream<User?> userChanges();

  Future<void> signInWithGoogle();
  Future<void> sendPhoneOtp(String e164Phone);
  Future<void> verifyPhoneOtp(String e164Phone, String code);
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  /// [_googleWebClientId] is the Google Sign-In web client ID.
  /// [beforeSignOut] runs while the session is still valid, for clean-up
  /// that needs it (removing this phone's push token).
  SupabaseAuthRepository(
    this._client,
    this._googleWebClientId, {
    this.beforeSignOut,
  });

  final SupabaseClient _client;
  final String _googleWebClientId;
  final Future<void> Function()? beforeSignOut;
  Future<void>? _googleInit;

  @override
  Stream<User?> userChanges() async* {
    yield _client.auth.currentUser;
    yield* _client.auth.onAuthStateChange.map((state) => state.session?.user);
  }

  @override
  Future<void> signInWithGoogle() async {
    final google = GoogleSignIn.instance;
    _googleInit ??= google.initialize(serverClientId: _googleWebClientId);
    try {
      await _googleInit;
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailureException(AuthFailure.unknown);
      }
      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } on GoogleSignInException catch (e) {
      throw AuthFailureException(
        e.code == GoogleSignInExceptionCode.canceled
            ? AuthFailure.cancelled
            : AuthFailure.unknown,
      );
    } on AuthException catch (e) {
      throw AuthFailureException(_mapAuthException(e));
    }
  }

  @override
  Future<void> sendPhoneOtp(String e164Phone) async {
    try {
      await _client.auth.signInWithOtp(phone: e164Phone);
    } on AuthException catch (e) {
      throw AuthFailureException(_mapAuthException(e));
    }
  }

  @override
  Future<void> verifyPhoneOtp(String e164Phone, String code) async {
    try {
      await _client.auth.verifyOTP(
        phone: e164Phone,
        token: code,
        type: OtpType.sms,
      );
    } on AuthException catch (e) {
      throw AuthFailureException(_mapAuthException(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await beforeSignOut?.call();
    } on Object {
      // Clean-up is best effort; signing out must still work offline.
    }
    await _client.auth.signOut();
    try {
      await GoogleSignIn.instance.signOut();
    } on Object {
      // Not signed in with Google, or plugin unavailable: nothing to undo.
    }
  }

  static AuthFailure _mapAuthException(AuthException e) {
    final code = e.code ?? '';
    if (e.statusCode == '429' || code.contains('rate_limit')) {
      return AuthFailure.tooManyAttempts;
    }
    if (code == 'otp_expired' ||
        code.contains('invalid') ||
        e.statusCode == '403') {
      return AuthFailure.invalidCode;
    }
    if (e is AuthRetryableFetchException) return AuthFailure.network;
    return AuthFailure.unknown;
  }
}
