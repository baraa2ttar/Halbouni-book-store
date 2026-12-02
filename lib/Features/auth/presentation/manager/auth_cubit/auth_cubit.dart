import 'package:adv/Features/auth/domain/entities/auth_entity.dart';
import 'package:adv/Features/auth/domain/errors/password_reset_failure.dart';
import 'package:adv/Features/auth/domain/repos/auth_repo.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:adv/core/errors/failure.dart';
import 'package:adv/core/helpers/validation_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._authRepo) : super(AuthInitial());

  final AuthRepo _authRepo;

  Future<void> signUp({
    required String email,
    required String password,
  }) async {
    emit(AuthLoading());
    final result = await _authRepo.signUp(email: email, password: password);
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) {
        // No accessToken means Supabase created the account but returned no
        // session — email confirmation is pending. The user is NOT actually
        // signed in yet, so nothing was synced to `profiles`. Don't claim
        // success here; that false-positive is what broke onboarding sync.
        if (user.accessToken == null) {
          emit(AuthEmailConfirmationRequired(user.email));
        } else {
          emit(AuthAuthenticated(user, fromSignUp: true));
        }
      },
    );
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    emit(AuthLoading());
    final result = await _authRepo.signIn(email: email, password: password);
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthAuthenticated(user, fromSignUp: false)),
    );
  }

  void reset() => emit(AuthInitial());

  Future<void> signOut() async {
    emit(AuthLoading());
    final result = await _authRepo.signOut();
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (_) => emit(AuthInitial()),
    );
  }

  /// Step 1: ask Supabase to email a code. Validation is done here as well as
  /// in the form so a direct cubit call cannot send a malformed address.
  Future<void> requestPasswordReset(String email) async {
    final trimmed = email.trim();
    final validation = ValidationService.email(trimmed);
    if (validation != null) {
      emit(PasswordResetValidationFailed('email', validation));
      return;
    }

    emit(AuthLoading());
    final result = await _authRepo.requestPasswordReset(trimmed);
    result.fold(
      (failure) => emit(_resetFailureState(failure)),
      (_) => emit(PasswordResetCodeSent(trimmed)),
    );
  }

  /// Step 2: validate locally, verify the code, then set the new password.
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final trimmedCode = code.trim();
    final codeError = ValidationService.resetCode(trimmedCode);
    if (codeError != null) {
      emit(PasswordResetValidationFailed('code', codeError));
      return;
    }
    final passwordError = ValidationService.password(newPassword);
    if (passwordError != null) {
      emit(PasswordResetValidationFailed('newPassword', passwordError));
      return;
    }
    final confirmError = ValidationService.passwordConfirmation(
      confirmPassword,
      newPassword,
    );
    if (confirmError != null) {
      emit(PasswordResetValidationFailed('confirmPassword', confirmError));
      return;
    }

    emit(AuthLoading());
    final result = await _authRepo.confirmPasswordReset(
      email: email.trim(),
      code: trimmedCode,
      newPassword: newPassword,
    );
    result.fold(
      (failure) => emit(_resetFailureState(failure)),
      (user) => emit(PasswordResetSucceeded(user)),
    );
  }

  /// Only typed failures carry a message safe for customers. Anything else is
  /// replaced with the neutral friendly error, never the raw exception text.
  PasswordResetFailed _resetFailureState(Failure failure) {
    if (failure is PasswordResetFailure) {
      return PasswordResetFailed(
        failure.message,
        canRetry: failure.canRetry,
      );
    }
    return PasswordResetFailed(AppStrings.friendlyError, canRetry: true);
  }
}
