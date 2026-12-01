part of 'auth_cubit.dart';

sealed class AuthState {}

final class AuthInitial extends AuthState {}

final class AuthLoading extends AuthState {}

final class AuthAuthenticated extends AuthState {
  AuthAuthenticated(this.user, {this.fromSignUp = false});

  final AuthEntity user;

  /// When true, [user] arrived from [AuthCubit.signUp] — UI should branch (e.g. interests / profile onboarding).
  final bool fromSignUp;
}

/// Account was created but Supabase returned no session — email
/// confirmation is required before the user is actually signed in.
/// Treat this distinctly from [AuthAuthenticated]: nothing was synced to
/// `profiles` yet, and the app should not claim the user is logged in.
final class AuthEmailConfirmationRequired extends AuthState {
  AuthEmailConfirmationRequired(this.email);

  final String email;
}

final class AuthError extends AuthState {
  AuthError(this.message);

  final String message;
}

/// Step 1 finished. The customer may now enter the emailed code.
final class PasswordResetCodeSent extends AuthState {
  PasswordResetCodeSent(this.email);

  final String email;
}

/// Local validation failed; [field] lets the view show an inline error.
final class PasswordResetValidationFailed extends AuthState {
  PasswordResetValidationFailed(this.field, this.message);

  final String field;
  final String message;
}

/// A friendly, server-mapped reset failure. Raw messages never reach here.
final class PasswordResetFailed extends AuthState {
  PasswordResetFailed(this.message, {this.canRetry = false});

  final String message;
  final bool canRetry;
}

/// Recovery succeeded and a session was created.
final class PasswordResetSucceeded extends AuthState {
  PasswordResetSucceeded(this.user);

  final AuthEntity user;
}
