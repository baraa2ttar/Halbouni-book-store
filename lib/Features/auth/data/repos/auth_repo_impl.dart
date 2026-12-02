import 'package:adv/Features/auth/domain/entities/auth_entity.dart';
import 'package:adv/Features/auth/domain/errors/account_deletion_failure.dart';
import 'package:adv/Features/auth/domain/errors/password_reset_failure.dart';
import 'package:adv/Features/auth/domain/repos/auth_repo.dart';
import 'package:adv/Features/cart/domain/repos/cart_repo.dart';
import 'package:adv/Features/onboarding/domain/repos/onboarding_repo.dart';
import 'package:adv/Features/profile/domain/repos/profile_repo.dart';
import 'package:adv/core/errors/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepoImpl implements AuthRepo {
  AuthRepoImpl({
    SupabaseClient? client,
    ProfileRepo? profileRepo,
    OnboardingRepo? onboardingRepo,
    CartRepo? cartRepo,
  })  : _client = client ?? Supabase.instance.client,
        _profileRepo = profileRepo,
        _onboardingRepo = onboardingRepo,
        _cartRepo = cartRepo;

  final SupabaseClient _client;
  final ProfileRepo? _profileRepo;
  final OnboardingRepo? _onboardingRepo;
  final CartRepo? _cartRepo;

  @override
  Future<Either<Failure, AuthEntity>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        return left(ServerFailure('Sign in succeeded but user was not returned'));
      }
      await _ensureProfile(user);
      await _syncOnboardingProfile();
      return right(_mapSessionUser(user, response.session));
    } on AuthException catch (e) {
      return left(ServerFailure(e.message));
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, AuthEntity>> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        return left(ServerFailure('Sign up succeeded but user was not returned'));
      }
      await _ensureProfile(user);
      await _syncOnboardingProfile();
      return right(_mapSessionUser(user, response.session));
    } on AuthException catch (e) {
      return left(ServerFailure(e.message));
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    try {
      await _client.auth.signOut();
      // Prevent a leftover, never-synced draft from one account being
      // replayed onto whichever account signs in next on this device.
      await _clearOnboardingDraft();
      return right(null);
    } on AuthException catch (e) {
      return left(ServerFailure(e.message));
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> requestPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
      return right(null);
    } catch (e) {
      return left(PasswordResetFailure.fromMessage(e));
    }
  }

  @override
  Future<Either<Failure, AuthEntity>> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      // The recovery OTP establishes a session; updateUser then uses that
      // session to set the new password.
      final otpResponse = await _client.auth.verifyOTP(
        type: OtpType.recovery,
        email: email.trim(),
        token: code.trim(),
      );
      final updated = await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      final user = updated.user ?? otpResponse.user;
      if (user == null) {
        return left(
          PasswordResetFailure(PasswordResetFailureKind.generic),
        );
      }
      final session = otpResponse.session ?? _client.auth.currentSession;
      if (session == null) {
        // verifyOTP is expected to create a session. Without one we must not
        // claim the customer is signed in.
        return left(
          PasswordResetFailure(PasswordResetFailureKind.generic),
        );
      }
      return right(_mapSessionUser(user, session));
    } catch (e) {
      return left(PasswordResetFailure.fromMessage(e));
    }
  }

  @override
  Future<Either<Failure, void>> deleteAccount() async {
    try {
      await _client.rpc('delete_my_account');
    } catch (e) {
      return left(AccountDeletionFailure.fromMessage(e));
    }

    // The account is already gone: local cleanup failures must not be shown
    // as a failed deletion or give the customer a reason to retry the RPC.
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Ignore: verifyOTP/session cleanup is best-effort after deletion.
    }
    await _clearLocalUserDataAfterDeletion();
    return right(null);
  }

  Future<void> _clearOnboardingDraft() async {
    await _onboardingRepo?.clearPendingDraft();
  }

  Future<void> _clearLocalUserDataAfterDeletion() async {
    // Reuse the sign-out cleanup so a pending draft from the deleted account
    // can never be replayed onto the next account on this device.
    try {
      await _clearOnboardingDraft();
    } catch (_) {
      // Best effort only.
    }
    try {
      final result = await _cartRepo?.clearCart();
      result?.fold((_) {}, (_) {});
    } catch (_) {
      // Best effort only.
    }
  }

  Future<void> _ensureProfile(User user) async {
    final profileRepo = _profileRepo;
    if (profileRepo == null) return;
    await profileRepo.ensureProfile(
      userId: user.id,
      email: user.email ?? '',
    );
  }

  Future<void> _syncOnboardingProfile() async {
    final result = await _onboardingRepo?.syncPendingProfile();
    // The Either was previously discarded here, so a failed sync (RLS
    // rejection, dropped connection, a token not yet attached right after
    // signUp/signIn returns) was invisible: no log, no user-facing warning,
    // and the pending draft — while correctly left intact on failure — was
    // never retried unless the user happened to sign in again naturally
    // with the same local app data still present.
    result?.fold(
      (failure) => debugPrint(
        'Onboarding profile sync failed: ${failure.message}',
      ),
      (_) {},
    );
  }

  AuthEntity _mapSessionUser(User user, Session? session) {
    return AuthEntity(
      id: user.id,
      email: user.email ?? '',
      accessToken: session?.accessToken,
      userMetadata: _normalizeMetadata(user.userMetadata),
    );
  }

  /// Ensures numeric values use [num.toDouble] where applicable so later UI/business parsing does not rely on loose `num` coercion.
  Map<String, dynamic> _normalizeMetadata(Map<String, dynamic>? raw) {
    if (raw == null || raw.isEmpty) return const {};

    final out = <String, dynamic>{};
    for (final entry in raw.entries) {
      final v = entry.value;
      if (v is num) {
        out[entry.key] = v.toDouble();
      } else if (v is Map) {
        out[entry.key] = _normalizeMetadata(
          Map<String, dynamic>.from(v.map((k, val) => MapEntry(k.toString(), val))),
        );
      } else if (v is List) {
        out[entry.key] = _normalizeMetadataList(v);
      } else {
        out[entry.key] = v;
      }
    }
    return out;
  }

  List<dynamic> _normalizeMetadataList(List<dynamic> list) {
    return list.map((e) {
      if (e is num) return e.toDouble();
      if (e is Map) {
        return _normalizeMetadata(
          Map<String, dynamic>.from(e.map((k, val) => MapEntry(k.toString(), val))),
        );
      }
      if (e is List) return _normalizeMetadataList(e);
      return e;
    }).toList();
  }
}
