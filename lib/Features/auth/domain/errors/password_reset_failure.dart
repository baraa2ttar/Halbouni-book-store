import 'package:adv/core/constant/app_strings.dart';
import 'package:adv/core/errors/failure.dart';

/// Friendly, typed password-reset failure. The raw Supabase/PostgREST message
/// is never passed to the UI — only one of these fixed strings is.
enum PasswordResetFailureKind {
  invalidCode,
  rateLimit,
  network,
  generic,
}

class PasswordResetFailure extends Failure {
  PasswordResetFailure(this.kind)
      : super(_messageFor(kind));

  final PasswordResetFailureKind kind;

  bool get canRetry => kind != PasswordResetFailureKind.invalidCode;

  factory PasswordResetFailure.fromMessage(Object error) {
    final raw = error.toString().toLowerCase();

    if (_containsAny(raw, const [
      'too many requests',
      'rate limit',
      'rate-limit',
      'security purposes',
      'only request this after',
      'please wait',
      'try again in',
    ])) {
      return PasswordResetFailure(PasswordResetFailureKind.rateLimit);
    }

    if (_containsAny(raw, const [
      'invalid',
      'expired',
      'otp',
      'token',
      'verification',
      'recovery link',
      'code',
    ])) {
      return PasswordResetFailure(PasswordResetFailureKind.invalidCode);
    }

    if (_containsAny(raw, const [
      'socketexception',
      'clientexception',
      'timeoutexception',
      'failed host lookup',
      'connection refused',
      'network',
      'unreachable',
    ])) {
      return PasswordResetFailure(PasswordResetFailureKind.network);
    }

    return PasswordResetFailure(PasswordResetFailureKind.generic);
  }

  static bool _containsAny(String raw, List<String> needles) {
    for (final needle in needles) {
      if (raw.contains(needle)) return true;
    }
    return false;
  }

  static String _messageFor(PasswordResetFailureKind kind) {
    switch (kind) {
      case PasswordResetFailureKind.invalidCode:
        return AppStrings.passwordResetInvalidCode;
      case PasswordResetFailureKind.rateLimit:
        return AppStrings.passwordResetRateLimit;
      case PasswordResetFailureKind.network:
        return AppStrings.passwordResetNetworkError;
      case PasswordResetFailureKind.generic:
        return AppStrings.friendlyError;
    }
  }
}
