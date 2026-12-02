import 'package:adv/Features/auth/domain/errors/account_deletion_failure.dart';
import 'package:adv/Features/profile/presentation/manager/profile_cubit/profile_cubit.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_repos.dart';

ProfileCubit _cubit(FakeAuthRepo authRepo, {void Function()? resetUserData}) {
  return ProfileCubit(
    FakeProfileRepo(),
    FakeHomeRepo(),
    authRepo,
    resetUserData: resetUserData,
  );
}

void main() {
  group('ProfileCubit.deleteAccount', () {
    test('success resets global user data and emits deleted', () async {
      var resetCalls = 0;
      final authRepo = FakeAuthRepo(
        deleteAccountResult: const Right(null),
      );
      final cubit = _cubit(authRepo, resetUserData: () => resetCalls++);

      await cubit.deleteAccount();

      expect(authRepo.deleteAccountCallCount, 1);
      expect(resetCalls, 1);
      expect(cubit.state, isA<ProfileAccountDeleted>());
    });

    test('OPEN_ORDERS maps to the friendly in-progress order message', () async {
      final authRepo = FakeAuthRepo(
        deleteAccountResult: left(
          AccountDeletionFailure(AccountDeletionFailureKind.openOrders),
        ),
      );
      final cubit = _cubit(authRepo);

      await cubit.deleteAccount();

      expect(
        cubit.state,
        isA<ProfileAccountDeletionFailed>()
            .having(
              (s) => s.message,
              'message',
              AppStrings.openOrdersDeletionBlocked,
            )
            .having((s) => s.canRetry, 'canRetry', isFalse)
            .having((s) => s.requiresSignIn, 'requiresSignIn', isFalse),
      );
    });

    test('generic failure is friendly and retryable', () async {
      final authRepo = FakeAuthRepo(
        deleteAccountResult: left(
          AccountDeletionFailure(AccountDeletionFailureKind.generic),
        ),
      );
      final cubit = _cubit(authRepo);

      await cubit.deleteAccount();

      expect(
        cubit.state,
        isA<ProfileAccountDeletionFailed>()
            .having((s) => s.message, 'message', AppStrings.friendlyError)
            .having((s) => s.canRetry, 'canRetry', isTrue),
      );
    });

    test('DELETE confirmation gate requires the exact word', () {
      final cubit = _cubit(FakeAuthRepo());

      expect(cubit.canDeleteAccount(' DELETE '), isTrue);
      expect(cubit.canDeleteAccount('delete'), isFalse);
      expect(cubit.canDeleteAccount(''), isFalse);
      expect(cubit.canDeleteAccount('DELETE ME'), isFalse);
    });
  });
}
