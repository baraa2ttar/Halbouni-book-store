import 'package:adv/Features/auth/domain/errors/account_deletion_failure.dart';
import 'package:adv/Features/auth/domain/repos/auth_repo.dart';
import 'package:adv/Features/Home/domain/entities/product_entity.dart';
import 'package:adv/Features/Home/domain/repos/home_repo.dart';
import 'package:adv/Features/profile/domain/entities/profile_entity.dart';
import 'package:adv/Features/profile/domain/repos/profile_repo.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(
    this._profileRepo,
    this._homeRepo,
    this._authRepo, {
    void Function()? resetUserData,
  })  : _resetUserData = resetUserData,
        super(const ProfileInitial());

  final ProfileRepo _profileRepo;
  final HomeRepo _homeRepo;
  final AuthRepo _authRepo;
  final void Function()? _resetUserData;

  Future<void> loadProfile() async {
    emit(const ProfileLoading());
    final profileResult = await _profileRepo.fetchProfile();
    await profileResult.fold(
      (failure) async => emit(ProfileFailure(failure.message)),
      (profile) async {
        final categoriesResult = await _homeRepo.fetchCategories();
        // Profile interests are stored as category names — map them to ids.
        final interestIds = categoriesResult.fold(
          (_) => <String, String>{},
          (categories) => {
            for (final category in categories)
              category.name.trim().toLowerCase(): category.id,
          },
        );

        final booksByCategory = <String, List<ProductEntity>>{};
        for (final category in profile.interests) {
          final categoryId = interestIds[category.trim().toLowerCase()];
          if (categoryId == null) continue;
          final booksResult =
              await _homeRepo.fetchProductsByCategory(categoryId: categoryId);
          booksResult.fold(
            (_) {},
            (books) => booksByCategory[category] = books.take(6).toList(),
          );
        }
        emit(ProfileLoaded(profile: profile, booksByCategory: booksByCategory));
      },
    );
  }

  Future<void> signOut() async {
    emit(const ProfileSigningOut());
    final result = await _authRepo.signOut();
    result.fold(
      (failure) => emit(ProfileFailure(failure.message)),
      (_) => emit(const ProfileSignedOut()),
    );
  }

  /// The dialog's confirm button stays disabled until this returns true.
  bool canDeleteAccount(String confirmation) =>
      confirmation.trim() == AppStrings.deleteAccountConfirmationWord;

  Future<void> deleteAccount() async {
    emit(const ProfileAccountDeleting());
    final result = await _authRepo.deleteAccount();
    result.fold(
      (failure) {
        if (failure is AccountDeletionFailure) {
          emit(
            ProfileAccountDeletionFailed(
              failure.message,
              requiresSignIn: failure.requiresSignIn,
              canRetry: failure.canRetry,
            ),
          );
          return;
        }
        emit(
          ProfileAccountDeletionFailed(
            AppStrings.friendlyError,
            canRetry: true,
          ),
        );
      },
      (_) {
        // The account is already deleted; any route-scoped cubit holding user
        // data will be disposed when the view navigates home. Reset the global
        // cubit(s) explicitly so a later visitor cannot see stale user data.
        _resetUserData?.call();
        emit(const ProfileAccountDeleted());
      },
    );
  }
}
