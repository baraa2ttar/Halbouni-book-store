import 'dart:async';

import 'package:adv/Features/Home/presentation/views/widgets/custom_detailed_book_item.dart';
import 'package:adv/Features/profile/domain/entities/profile_entity.dart';
import 'package:adv/Features/profile/presentation/manager/profile_cubit/profile_cubit.dart';
import 'package:adv/core/exports/ui_exports.dart';
import 'package:adv/core/routing/app_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    // Rebuild (and reload the profile) whenever the session actually
    // changes, instead of trusting a one-time read of currentSession — that
    // stale read is what made this page contradict the sign-up flow.
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (!mounted) return;
      // Sign-out navigation is driven by ProfileCubit state. Rebuilding to the
      // guest body here would remove the listener before it can navigate.
      if (data.event == AuthChangeEvent.signedOut) return;
      if (data.event == AuthChangeEvent.signedIn) {
        // Signing in from the guest screen here often navigates away in the
        // same frame (e.g. straight to Home), which closes this route's
        // ProfileCubit. `mounted` alone doesn't catch that race — check the
        // cubit itself before touching it.
        final cubit = context.read<ProfileCubit>();
        if (!cubit.isClosed) {
          cubit.loadProfile();
        }
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.white,
        foregroundColor: AppColor.titleColor,
        elevation: 0,
      ),
      body: session == null ? _buildGuestBody(context) : _buildProfileBody(context),
    );
  }

  Widget _buildGuestBody(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_outline, size: 72, color: AppColor.greyColor),
            SizedBox(height: context.ph(16)),
            Text(
              'Sign in to view your profile and favorite categories',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: context.fs(16), color: AppColor.titleColor),
            ),
            SizedBox(height: context.ph(24)),
            FilledButton(
              onPressed: () => context.push(AppRouter.kAuthSignIn),
              style: FilledButton.styleFrom(
                backgroundColor: AppColor.primaryColor,
                foregroundColor: Colors.white,
                minimumSize: Size(context.buttonWidth, 48),
              ),
              child: const Text('Sign in'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileBody(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      listener: (context, state) {
        if (state is ProfileSignedOut) {
          context.go(AppRouter.kAuthSignIn);
        } else if (state is ProfileAccountDeleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.accountDeleted)),
          );
          context.go(AppRouter.kHomeView);
        } else if (state is ProfileAccountDeletionFailed) {
          if (state.requiresSignIn) {
            context.go(AppRouter.kAuthSignIn);
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        } else if (state is ProfileFailure && state.message.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      builder: (context, state) {
        if (state is ProfileInitial ||
            state is ProfileLoading ||
            state is ProfileSigningOut ||
            state is ProfileAccountDeleting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is ProfileFailure) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(state.message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.read<ProfileCubit>().loadProfile(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (state is ProfileAccountDeletionFailed) {
          return Center(
            child: Padding(
              padding: EdgeInsetsDirectional.all(24.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message, textAlign: TextAlign.center),
                  SizedBox(height: 16.h),
                  if (state.canRetry)
                    FilledButton(
                      onPressed: () =>
                          context.read<ProfileCubit>().deleteAccount(),
                      child: Text(AppStrings.retry),
                    ),
                ],
              ),
            ),
          );
        }
        if (state is ProfileLoaded) {
          return _ProfileContent(state: state);
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({required this.state});

  final ProfileLoaded state;

  @override
  Widget build(BuildContext context) {
    final profile = state.profile;

    return SingleChildScrollView(
      padding: EdgeInsets.all(context.horizontalPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ProfileHeader(email: profile.email),
          SizedBox(height: context.ph(20)),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push(AppRouter.kOrdersView),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text(AppStrings.myOrders),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColor.titleColor,
                side: BorderSide(color: AppColor.lightgrayColor),
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ),
          SizedBox(height: context.ph(20)),
          if (profile.gender != null || profile.ageRange != null)
            _InfoRow(
              gender: profile.gender,
              ageRange: profile.ageRange,
            ),
          SizedBox(height: context.ph(24)),
          if (profile.isIncomplete) ...[
            Text(
              _incompleteProfileMessage(profile),
              style: TextStyle(
                color: AppColor.darkGreyColor,
                fontSize: context.fs(14),
              ),
            ),
            SizedBox(height: context.ph(12)),
            FilledButton(
              onPressed: () => context.push(
                AppRouter.profileRecoveryPath(
                  missingGender: !profile.hasGender,
                  missingAge: !profile.hasAgeRange,
                  missingInterests: !profile.hasInterests,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColor.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: Text(
                profile.hasInterests
                    ? 'Complete your profile'
                    : 'Choose your interests',
              ),
            ),
            SizedBox(height: context.ph(24)),
          ],
          Text(
            'Favorite categories',
            style: AppTextStyles.titleText(context),
          ),
          SizedBox(height: context.ph(12)),
          if (profile.interests.isEmpty)
            Text(
              'No categories saved yet.',
              style: TextStyle(color: AppColor.darkGreyColor, fontSize: context.fs(14)),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: profile.interests
                  .map(
                    (interest) => Chip(
                      label: Text(interest),
                      backgroundColor: AppColor.primaryColor.withValues(alpha: 0.12),
                      labelStyle: TextStyle(
                        color: AppColor.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                  .toList(),
            ),
          SizedBox(height: context.ph(28)),
          ...profile.interests.map((category) {
            final books = state.booksByCategory[category] ?? [];
            if (books.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: EdgeInsets.only(bottom: context.ph(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Books in $category',
                    style: AppTextStyles.textStyle18.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...books.map((product) => CustomDetailedBookItem(product: product)),
                ],
              ),
            );
          }),
          SizedBox(height: context.ph(12)),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.read<ProfileCubit>().signOut(),
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColor.settingsRedColor,
                side: BorderSide(color: AppColor.settingsRedColor),
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ),
          if (kAccountDeletionEnabled) ...[
            SizedBox(height: context.ph(12)),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showDeleteAccountDialog(context),
                icon: const Icon(Icons.delete_outline),
                label: const Text(AppStrings.deleteAccount),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColor.settingsRedColor,
                  side: BorderSide(color: AppColor.settingsRedColor),
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
          ],
          SizedBox(height: context.ph(24)),
        ],
      ),
    );
  }

  Future<void> _showDeleteAccountDialog(BuildContext context) async {
    final cubit = context.read<ProfileCubit>();
    final confirmation = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setState) {
            return AlertDialog(
              title: const Text(AppStrings.deleteAccountDialogTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(AppStrings.deleteAccountDialogMessage),
                  SizedBox(height: 16.h),
                  TextField(
                    controller: confirmation,
                    decoration: const InputDecoration(
                      hintText: AppStrings.deleteAccountConfirmationHint,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text(AppStrings.cancel),
                ),
                FilledButton(
                  onPressed: cubit.canDeleteAccount(confirmation.text)
                      ? () => Navigator.of(dialogContext).pop(true)
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColor.settingsRedColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(AppStrings.deleteAccountConfirm),
                ),
              ],
            );
          },
        );
      },
    );
    confirmation.dispose();
    if (confirmed != true || !context.mounted) return;
    await cubit.deleteAccount();
  }

  String _incompleteProfileMessage(ProfileEntity profile) {
    final missing = <String>[];
    if (!profile.hasInterests) missing.add('interests');
    if (!profile.hasGender) missing.add('gender');
    if (!profile.hasAgeRange) missing.add('age');
    if (missing.isEmpty) return '';
    if (missing.length == 1) {
      return 'You still need to set your ${missing.first}.';
    }
    final last = missing.removeLast();
    return 'You still need to set ${missing.join(', ')} and $last.';
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: AppColor.primaryColor.withValues(alpha: 0.15),
          child: Icon(Icons.person, size: 36, color: AppColor.primaryColor),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Account',
                style: AppTextStyles.titleText(context),
              ),
              const SizedBox(height: 4),
              Text(
                email,
                style: TextStyle(color: AppColor.darkGreyColor, fontSize: context.fs(14)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({this.gender, this.ageRange});

  final String? gender;
  final String? ageRange;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (gender != null)
          _InfoChip(
            icon: Icons.wc,
            label: gender!.replaceAll('_', ' '),
          ),
        if (gender != null && ageRange != null) const SizedBox(width: 8),
        if (ageRange != null)
          _InfoChip(
            icon: Icons.cake_outlined,
            label: ageRange!,
          ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColor.lightColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColor.primaryColor),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: context.fs(13))),
        ],
      ),
    );
  }
}
