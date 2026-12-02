import 'package:adv/Features/auth/presentation/manager/auth_cubit/auth_cubit.dart';
import 'package:adv/core/exports/ui_exports.dart';
import 'package:adv/core/helpers/validation_service.dart';
import 'package:adv/core/routing/app_router.dart';
import 'package:adv/core/services/setup_service_locator.dart';
import 'package:adv/Features/onboarding/domain/use_cases/complete_onboarding_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class AuthSignInView extends StatefulWidget {
  const AuthSignInView({super.key});

  @override
  State<AuthSignInView> createState() => _AuthSignInViewState();
}

class _AuthSignInViewState extends State<AuthSignInView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign in'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) async {
            if (state is AuthAuthenticated && !state.fromSignUp) {
              final routerState = GoRouterState.of(context);
              final completeOnboarding =
                  AppRouter.parseCompleteOnboarding(routerState);
              if (completeOnboarding) {
                // The staged interests were synced to `profiles` by
                // AuthRepoImpl.signIn()'s automatic syncPendingProfile()
                // call — just mark onboarding done and continue.
                await getIt.get<CompleteOnboardingUseCase>()();
                if (!context.mounted) return;
              }
              final redirect = routerState.uri.queryParameters['redirect'];
              context.go(
                (redirect != null && redirect.isNotEmpty)
                    ? redirect
                    : AppRouter.kHomeView,
              );
            } else if (state is AuthError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message)),
              );
            }
          },
          builder: (context, state) {
            final loading = state is AuthLoading;

            return SingleChildScrollView(
              padding: EdgeInsets.all(24.w),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _email,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      enabled: !loading,
                      validator: ValidationService.email,
                    ),
                    SizedBox(height: 16.h),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password'),
                      autofillHints: const [AutofillHints.password],
                      enabled: !loading,
                      validator: ValidationService.password,
                    ),
                    SizedBox(height: 28.h),
                    FilledButton(
                      onPressed: loading
                          ? null
                          : () {
                              if (!_formKey.currentState!.validate()) return;
                              context.read<AuthCubit>().signIn(
                                    email: _email.text,
                                    password: _password.text,
                                  );
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColor.primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: loading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Sign in'),
                    ),
                    TextButton(
                      onPressed: loading
                          ? null
                          : () {
                              final redirect = GoRouterState.of(context)
                                  .uri
                                  .queryParameters['redirect'];
                              context.push(
                                AppRouter.passwordResetPath(redirect: redirect),
                              );
                            },
                      child: Text(
                        AppStrings.forgotPassword,
                        style: TextStyle(color: AppColor.primaryColor),
                      ),
                    ),
                    TextButton(
                      onPressed: loading
                          ? null
                          : () {
                              final completeOnboarding =
                                  AppRouter.parseCompleteOnboarding(
                                GoRouterState.of(context),
                              );
                              context.push(
                                completeOnboarding
                                    ? AppRouter.signUpToCompleteOnboardingPath()
                                    : AppRouter.kAuthSignUp,
                              );
                            },
                      child: Text(
                        'New here? Sign up',
                        style: TextStyle(color: AppColor.primaryColor),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
