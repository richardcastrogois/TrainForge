import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:trainforge/core/config/app_config.dart';
import 'package:trainforge/core/log/app_logger.dart';
import '../domain/auth_user.dart';
import '../domain/auth_profile.dart';
import 'auth_api.dart';
import 'auth_storage.dart';
import 'profile_photos.dart';
import '../../nutrition/data/nutrition_local_store.dart';

class AuthRepository implements SessionRepository, LateSessionEnd {
  @override
  void Function(String accountId)? onSessionEnded;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final AuthApi _api;
  final AuthStorage _storage;
  final Future<bool> Function(String) _accountErased;
  final Future<bool> Function(String) _accountLocked;
  final Future<void> Function(String) _unlockAccount;
  AuthRepository({
    AuthApi? api,
    AuthStorage? storage,
    Future<bool> Function(String)? accountErased,
    Future<bool> Function(String)? accountLocked,
    Future<void> Function(String)? unlockAccount,
  }) : _api = api ?? AuthApi(),
       _storage = storage ?? AuthStorage(),
       _accountErased = accountErased ?? NutritionLocalStore.isErased,
       _accountLocked = accountLocked ?? NutritionLocalStore.isLocked,
       _unlockAccount = unlockAccount ?? NutritionLocalStore.unlockAccount;

  static Future<void>? _initialization;
  Future<void> _ensureInitialized() async {
    AppConfig.validate();
    if (kIsWeb || AppConfig.googleServerClientId.isEmpty) {
      throw StateError('Login Google indisponível: configure o client ID Web.');
    }
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        AppConfig.googleIosClientId.isEmpty) {
      throw StateError('OAuth iOS ainda não configurado.');
    }
    final pending = _initialization ??= _googleSignIn.initialize(
      serverClientId: AppConfig.googleServerClientId,
      clientId: defaultTargetPlatform == TargetPlatform.iOS
          ? AppConfig.googleIosClientId
          : null,
    );
    try {
      await pending;
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<AuthUser> signInWithGoogle() async {
    await _ensureInitialized();
    GoogleSignInAccount account;
    try {
      account = await _googleSignIn.authenticate();
    } on GoogleSignInException catch (error) {
      if (error.code.name == "canceled") {
        throw const SessionException(SessionFailure.cancelled);
      }
      if (error.code.name == "clientConfigurationError") {
        throw const SessionException(SessionFailure.configuration);
      }
      rethrow;
    }
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google não retornou credencial.');
    }
    final session = await _api.loginWithGoogleIdToken(idToken);
    await _storage.saveSession(session);
    await ProfilePhotos.instance.setGoogle(session.id, account.photoUrl);
    await _unlockAccount(session.id);
    return session;
  }

  @override
  Future<AuthProfile> signIn() async {
    final session = await signInWithGoogle();
    return AuthProfile(
      id: session.id,
      name: session.name,
      email: session.email,
      image: session.image,
    );
  }

  /// Google account picture without showing anything (null when the
  /// account is not available silently).
  Future<String?> googlePhotoUrl() async {
    try {
      await _ensureInitialized();
      final account = await _googleSignIn.attemptLightweightAuthentication();
      return account?.photoUrl;
    } catch (_) {
      return null;
    }
  }

  Future<bool> isAuthenticated() async {
    try {
      return await restoreSession() != null;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) return false;
      rethrow;
    }
  }

  /// How long the opening waits for the server before using the profile kept
  /// on the phone: shorter than the screen's own limit (AuthController).
  static const patience = Duration(seconds: 6);

  @override
  Future<AuthProfile?> restoreSession() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return null;
    final answer = _api.getMe();
    try {
      final profile = AuthProfile.fromJson(
        await answer.timeout(
          patience,
          onTimeout: () => throw DioException.connectionTimeout(
            timeout: patience,
            requestOptions: RequestOptions(path: '/api/v1/me'),
          ),
        ),
      );
      if (await _accountErased(profile.id)) {
        await _storage.clearIfAccessToken(token);
        return null;
      }
      await _storage.cacheProfile(token, profile);
      await _unlockAccount(profile.id);
      return profile;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        // The person had a session: the screen says it ended, instead of
        // looking like the app forgot them.
        await _storage.clearIfAccessToken(token);
        AppLogger.info('session_ended cause=unauthorized', tag: 'AUTH');
        rethrow;
      }
      // A cached profile unlocks only account-scoped local data. All HTTP
      // operations still require live authorization and the normal interceptor.
      if (error.response == null || (error.response?.statusCode ?? 0) >= 500) {
        // The token may have been renewed before the failure.
        final current = await _storage.getToken() ?? token;
        final cached = await _storage.offlineProfile(current);
        if (cached != null &&
            !await _accountErased(cached.id) &&
            !await _accountLocked(cached.id)) {
          if (error.response == null) _watch(answer, token, cached.id);
          return cached;
        }
      }
      rethrow;
    }
  }

  /// The answer may still arrive after [patience]. If it refuses the session,
  /// the screen must know; unless the person has signed in again meanwhile.
  void _watch(Future<Object?> answer, String token, String accountId) {
    answer
        .then<void>(
          (_) {},
          onError: (Object error) async {
            if (error is! DioException || error.response?.statusCode != 401) {
              return;
            }
            await _storage.clearIfAccessToken(token);
            if (await _storage.getToken() != null) return;
            AppLogger.info(
              'session_ended cause=late_unauthorized',
              tag: 'AUTH',
            );
            onSessionEnded?.call(accountId);
          },
        )
        .ignore();
  }

  Future<Map<String, dynamic>> getMe() => _api.getMe();
  @override
  Future<void> logout() async {
    final refresh = await _storage.getRefreshToken();
    // Failure remains visible/retryable; never claim server revocation offline.
    if (refresh != null && refresh.isNotEmpty) await _api.logout(refresh);
    if (refresh != null) {
      await _storage.clearIfRefreshToken(refresh);
    } else {
      final access = await _storage.getToken();
      if (access != null) await _storage.clearIfAccessToken(access);
    }
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }
}
