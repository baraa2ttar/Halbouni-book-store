import 'package:adv/Features/auth/domain/entities/auth_entity.dart';
import 'package:adv/Features/auth/domain/errors/password_reset_failure.dart';
import 'package:adv/Features/auth/presentation/manager/auth_cubit/auth_cubit.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:adv/core/errors/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_repos.dart';

void main() {
  group('AuthCubit password reset', () {
    test('request ok sends a trimmed email and shows the neutral message', () async {
      final repo = FakeAuthRepo();
      final cubit = AuthCubit(repo);

      await cubit.requestPasswordReset('  Reader@Example.com  ');

      expect(
        cubit.state,
        isA<PasswordResetCodeSent>()
            .having((s) => s.email, 'email', 'Reader@Example.com'),
      );
      expect(repo.lastRequestResetEmail, 'Reader@Example.com');
    });

    test('request failure never surfaces the raw server message', () async {
      final repo = FakeAuthRepo(
        requestResetFailure: ServerFailure('raw SMTP detail: user not found'),
      );
      final cubit = AuthCubit(repo);

      await cubit.requestPasswordReset('reader@example.com');

      expect(
        cubit.state,
        isA<PasswordResetFailed>()
            .having((s) => s.message, 'message', AppStrings.friendlyError)
            .having((s) => s.canRetry, 'canRetry', isTrue),
      );
    });

    test('wrong or expired code maps to a friendly non-retryable error', () async {
      final repo = FakeAuthRepo(
        confirmResetResult: left(
          PasswordResetFailure(PasswordResetFailureKind.invalidCode),
        ),
      );
      final cubit = AuthCubit(repo);

      await cubit.confirmPasswordReset(
        email: 'reader@example.com',
        code: ' 123456 ',
        newPassword: 'secret123',
        confirmPassword: 'secret123',
      );

      expect(
        cubit.state,
        isA<PasswordResetFailed>()
            .having(
              (s) => s.message,
              'message',
              AppStrings.passwordResetInvalidCode,
            )
            .having((s) => s.canRetry, 'canRetry', isFalse),
      );
      expect(repo.lastConfirmCode, '123456');
    });

    test('weak password is rejected before calling the repo', () async {
      final repo = FakeAuthRepo();
      final cubit = AuthCubit(repo);

      await cubit.confirmPasswordReset(
        email: 'reader@example.com',
        code: '123456',
        newPassword: '12345',
        confirmPassword: '12345',
      );

      expect(
        cubit.state,
        isA<PasswordResetValidationFailed>()
            .having((s) => s.field, 'field', 'newPassword'),
      );
      expect(repo.confirmPasswordResetCallCount, 0);
    });

    test('mismatched confirmation is rejected before calling the repo', () async {
      final repo = FakeAuthRepo();
      final cubit = AuthCubit(repo);

      await cubit.confirmPasswordReset(
        email: 'reader@example.com',
        code: '123456',
        newPassword: 'secret123',
        confirmPassword: 'different1',
      );

      expect(
        cubit.state,
        isA<PasswordResetValidationFailed>()
            .having((s) => s.field, 'field', 'confirmPassword')
            .having(
              (s) => s.message,
              'message',
              AppStrings.passwordResetConfirmMismatch,
            ),
      );
      expect(repo.confirmPasswordResetCallCount, 0);
    });

    test('success creates a signed-in user', () async {
      const user = AuthEntity(
        id: 'user-9',
        email: 'reader@example.com',
        accessToken: 'new-session',
      );
      final repo = FakeAuthRepo(confirmResetResult: right(user));
      final cubit = AuthCubit(repo);

      await cubit.confirmPasswordReset(
        email: ' reader@example.com ',
        code: ' 98765 ',
        newPassword: 'secret123',
        confirmPassword: 'secret123',
      );

      expect(
        cubit.state,
        isA<PasswordResetSucceeded>().having((s) => s.user, 'user', user),
      );
      expect(repo.lastConfirmEmail, 'reader@example.com');
      expect(repo.lastConfirmCode, '98765');
      expect(repo.lastConfirmPassword, 'secret123');
    });
  });
}
