import 'dart:async';

import 'package:adv/Features/auth/presentation/manager/auth_cubit/auth_cubit.dart';
import 'package:adv/core/exports/ui_exports.dart';
import 'package:adv/core/helpers/validation_service.dart';
import 'package:adv/core/routing/app_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Password reset is a single route with two form steps: request a code, then
/// enter that code with the new password. Success is shown before navigation.
class AuthPasswordResetView extends StatefulWidget {
  const AuthPasswordResetView({super.key});

  @override
  State<AuthPasswordResetView> createState() => _AuthPasswordResetViewState();
}

class _AuthPasswordResetViewState extends State<AuthPasswordResetView> {
  final _emailFormKey = GlobalKey<FormState>();
  final _codeFormKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  Timer? _resendTimer;
  int _cooldownSeconds = 0;
  int _step = 0;
  String? _inlineError;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _cooldownSeconds = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _cooldownSeconds--;
        if (_cooldownSeconds <= 0) timer.cancel();
      });
    });
  }

  String get _redirectTarget {
    final redirect = GoRouterState.of(context).uri.queryParameters['redirect'];
    return (redirect != null && redirect.isNotEmpty)
        ? redirect
        : AppRouter.kHomeView;
  }

  void _submit() {
    if (_step == 0) {
      if (!_emailFormKey.currentState!.validate()) return;
      context.read<AuthCubit>().requestPasswordReset(_email.text);
      return;
    }
    if (!_codeFormKey.currentState!.validate()) return;
    context.read<AuthCubit>().confirmPasswordReset(
          email: _email.text,
          code: _code.text,
          newPassword: _password.text,
          confirmPassword: _confirmPassword.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.resetPasswordTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state is PasswordResetCodeSent) {
              _startResendCooldown();
              setState(() {
                _step = 1;
                _inlineError = null;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(AppStrings.passwordResetCodeSent)),
              );
            } else if (state is PasswordResetValidationFailed) {
              setState(() => _inlineError = state.message);
            } else if (state is PasswordResetFailed) {
              setState(() => _inlineError = state.message);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message)),
              );
            } else if (state is PasswordResetSucceeded) {
              final router = GoRouter.of(context);
              final target = _redirectTarget;
              _showSuccessDialog(
                context,
                onContinue: () => router.go(target),
              );
            }
          },
          builder: (context, state) {
            final loading = state is AuthLoading;
            return SingleChildScrollView(
              padding: EdgeInsetsDirectional.only(
                start: 24.w,
                end: 24.w,
                top: 24.h,
                bottom: 24.h,
              ),
              child: _step == 0
                  ? _buildEmailStep(loading)
                  : _buildCodeStep(state, loading),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmailStep(bool loading) {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.resetPasswordIntro,
            style: TextStyle(
              fontSize: context.fs(15),
              color: AppColor.darkGreyColor,
            ),
          ),
          SizedBox(height: 20.h),
          TextFormField(
            controller: _email,
            decoration: const InputDecoration(labelText: AppStrings.emailFieldName),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            enabled: !loading,
            validator: ValidationService.email,
          ),
          SizedBox(height: 20.h),
          _errorText(),
          FilledButton(
            onPressed: loading ? null : _submit,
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
                : const Text(AppStrings.sendResetCode),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeStep(AuthState state, bool loading) {
    final canRetry = state is PasswordResetFailed && state.canRetry;
    return Form(
      key: _codeFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.passwordResetCodeSent,
            style: TextStyle(
              fontSize: context.fs(15),
              color: AppColor.darkGreyColor,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            _email.text.trim(),
            style: TextStyle(
              fontSize: context.fs(14),
              color: AppColor.primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 20.h),
          TextFormField(
            controller: _code,
            decoration: const InputDecoration(
              labelText: AppStrings.resetCodeLabel,
              hintText: AppStrings.resetCodeHint,
            ),
            keyboardType: TextInputType.number,
            enabled: !loading,
            validator: ValidationService.resetCode,
          ),
          SizedBox(height: 16.h),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: AppStrings.newPasswordLabel,
            ),
            enabled: !loading,
            validator: ValidationService.password,
          ),
          SizedBox(height: 16.h),
          TextFormField(
            controller: _confirmPassword,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: AppStrings.confirmNewPasswordLabel,
            ),
            enabled: !loading,
            validator: (value) => ValidationService.passwordConfirmation(
              value,
              _password.text,
            ),
          ),
          SizedBox(height: 8.h),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: loading || _cooldownSeconds > 0
                  ? null
                  : () => context.read<AuthCubit>().requestPasswordReset(
                        _email.text,
                      ),
              child: Text(
                _cooldownSeconds > 0
                    ? AppStrings.resendResetCodeIn(_cooldownSeconds)
                    : AppStrings.resendResetCode,
              ),
            ),
          ),
          _errorText(),
          if (canRetry)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: loading ? null : _submit,
                child: const Text(AppStrings.retry),
              ),
            ),
          SizedBox(height: 12.h),
          FilledButton(
            onPressed: loading ? null : _submit,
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
                : const Text(AppStrings.resetPasswordAction),
          ),
        ],
      ),
    );
  }

  Widget _errorText() {
    final error = _inlineError;
    if (error == null || error.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: 8.h),
      child: Text(
        error,
        style: TextStyle(color: AppColor.settingsRedColor, fontSize: context.fs(13)),
      ),
    );
  }

  void _showSuccessDialog(
    BuildContext context, {
    required VoidCallback onContinue,
  }) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.resetPasswordTitle),
        content: const Text(AppStrings.passwordResetSuccess),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onContinue();
            },
            child: const Text(AppStrings.continueAction),
          ),
        ],
      ),
    );
  }
}
