import 'package:adv/Features/auth/domain/entities/auth_entity.dart';
import 'package:adv/core/errors/failure.dart';
import 'package:dartz/dartz.dart';

abstract interface class AuthRepo {
  Future<Either<Failure, AuthEntity>> signUp({
    required String email,
    required String password,
  });

  Future<Either<Failure, AuthEntity>> signIn({
    required String email,
    required String password,
  });

  Future<Either<Failure, void>> signOut();

  /// Sends a one-time recovery code. Always succeeds from the customer's point
  /// of view unless the request itself failed (network / rate limit); the repo
  /// must not reveal whether an account exists for the email.
  Future<Either<Failure, void>> requestPasswordReset(String email);

  /// Verifies the emailed code and sets the new password. The recovery OTP
  /// creates a session, so a successful result is an authenticated user.
  Future<Either<Failure, AuthEntity>> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  });

  /// C4: deletes the current account. Past orders are anonymised by the server.
  Future<Either<Failure, void>> deleteAccount();
}
