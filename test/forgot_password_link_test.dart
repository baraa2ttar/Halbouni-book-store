import 'package:adv/Features/auth/presentation/manager/auth_cubit/auth_cubit.dart';
import 'package:adv/Features/auth/presentation/views/auth_sign_in_view.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_repos.dart';

void main() {
  testWidgets('sign-in shows the forgot-password link', (tester) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (context, child) => MaterialApp(
          home: BlocProvider(
            create: (_) => AuthCubit(FakeAuthRepo()),
            child: const AuthSignInView(),
          ),
        ),
      ),
    );

    expect(find.text(AppStrings.forgotPassword), findsOneWidget);
  });
}
