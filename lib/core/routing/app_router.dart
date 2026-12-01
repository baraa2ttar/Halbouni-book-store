import 'package:adv/Features/auth/presentation/manager/auth_cubit/auth_cubit.dart';
import 'package:adv/Features/auth/presentation/views/auth_password_reset_view.dart';
import 'package:adv/Features/auth/presentation/views/auth_sign_in_view.dart';
import 'package:adv/Features/auth/presentation/views/auth_sign_up_view.dart';
import 'package:adv/Features/Home/domain/entities/product_entity.dart';
import 'package:adv/Features/Home/presentation/views/home_view.dart';
import 'package:adv/Features/cart/presentation/views/cart_view.dart';
import 'package:adv/Features/cart/presentation/views/checkout_view.dart';
import 'package:adv/Features/onboarding/presentation/manager/onboarding_cubit.dart';
import 'package:adv/Features/onboarding/presentation/views/onboarding_screen.dart';
import 'package:adv/Features/orders/presentation/manager/checkout_cubit/checkout_cubit.dart';
import 'package:adv/Features/orders/presentation/manager/order_detail_cubit/order_detail_cubit.dart';
import 'package:adv/Features/orders/presentation/manager/orders_list_cubit/orders_list_cubit.dart';
import 'package:adv/Features/orders/presentation/views/order_detail_view.dart';
import 'package:adv/Features/orders/presentation/views/orders_list_view.dart';
import 'package:adv/Features/profile/presentation/manager/profile_cubit/profile_cubit.dart';
import 'package:adv/Features/profile/presentation/views/profile_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../Features/Home/presentation/views/book_details_view.dart';
import '../../Features/search/presentation/views/search_view.dart';
import '../../Features/splash/presentation/views/splash_view.dart';
import '../../Features/onboarding/domain/repos/onboarding_repo.dart';
import '../../Features/profile/domain/repos/profile_repo.dart';
import '../services/setup_service_locator.dart';
import '../../Features/onboarding/domain/use_cases/complete_onboarding_use_case.dart';

abstract class AppRouter {
  static const kHomeView = '/homeView';
  static const kBookDetailsView = '/bookDetailsView';
  static const kSearchView = '/searchView';
  static const kCartView = '/cartView';
  static const kCheckoutView = '/checkout';
  static const kProfileView = '/profile';
  static const kOnboardingView = '/onboarding';
  static const kAuthSignIn = '/auth/sign-in';
  static const kAuthSignUp = '/auth/sign-up';
  static const kAuthResetPassword = '/auth/reset-password';
  static const kOrdersView = '/orders';
  static const kOrderDetailView = '/orders/:id';

  static String orderDetailPath(String id) => '$kOrdersView/$id';

  /// Orders are private. Send signed-out users to sign in, then return here.
  static String? _requireSignedIn(GoRouterState state) {
    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) return null;
    final redirect = Uri.encodeComponent(state.uri.toString());
    return '$kAuthSignIn?redirect=$redirect';
  }

  /// Query key: `?completeOnboarding=true` tells the sign-in/sign-up screens
  /// that a full set of onboarding choices is already staged locally and
  /// should be finalized (synced + marked complete) right after auth
  /// succeeds, instead of resuming the onboarding page flow.
  static const String completeOnboardingQuery = 'completeOnboarding';

  static bool parseCompleteOnboarding(GoRouterState state) {
    return state.uri.queryParameters[completeOnboardingQuery] == 'true';
  }

  static String signUpToCompleteOnboardingPath() {
    return '$kAuthSignUp?$completeOnboardingQuery=true';
  }

  static String signInToCompleteOnboardingPath() {
    return '$kAuthSignIn?$completeOnboardingQuery=true';
  }

  /// Preserves the original destination (e.g. checkout) across password reset.
  static String passwordResetPath({String? redirect}) {
    if (redirect == null || redirect.isEmpty) return kAuthResetPassword;
    return '$kAuthResetPassword?redirect=${Uri.encodeComponent(redirect)}';
  }

  /// Last index in [OnboardingScreen] `PageView` (interests / profile prep step).
  static const int onboardingLastPageIndex = 3;

  /// Query key: `?startPage=0` … `onboardingLastPageIndex` opens that onboarding step first.
  static const String onboardingStartPageQuery = 'startPage';

  /// Query key: `?recovery=true` opens onboarding as signed-in profile repair
  /// (skip welcome; only visit fields that are still missing).
  static const String onboardingRecoveryQuery = 'recovery';
  static const String onboardingNeedsAgeQuery = 'needsAge';
  static const String onboardingNeedsInterestsQuery = 'needsInterests';

  static String onboardingPath({int startPage = 0}) {
    final clamped = startPage.clamp(0, onboardingLastPageIndex);
    return '$kOnboardingView?$onboardingStartPageQuery=$clamped';
  }

  /// Signed-in users with an incomplete profile reuse the existing gender /
  /// age / interests pages instead of a separate editor.
  static String profileRecoveryPath({
    required bool missingGender,
    required bool missingAge,
    required bool missingInterests,
  }) {
    final startPage = missingGender
        ? 1
        : missingAge
            ? 2
            : onboardingLastPageIndex;
    return '$kOnboardingView?$onboardingStartPageQuery=$startPage'
        '&$onboardingRecoveryQuery=true'
        '&$onboardingNeedsAgeQuery=$missingAge'
        '&$onboardingNeedsInterestsQuery=$missingInterests';
  }

  static int parseOnboardingStartPage(GoRouterState state) {
    final raw = state.uri.queryParameters[onboardingStartPageQuery];
    final parsed = int.tryParse(raw ?? '');
    if (parsed == null) return 0;
    return parsed.clamp(0, onboardingLastPageIndex);
  }

  static bool parseOnboardingRecovery(GoRouterState state) {
    return state.uri.queryParameters[onboardingRecoveryQuery] == 'true';
  }

  static bool _parseBoolQuery(GoRouterState state, String key) {
    return state.uri.queryParameters[key] == 'true';
  }

  static final GoRouter router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashView()),
      GoRoute(
        path: kOnboardingView,
        builder: (context, state) {
          final startPage = parseOnboardingStartPage(state);
          final isRecovery = parseOnboardingRecovery(state);
          return BlocProvider(
            create: (_) => OnboardingCubit(
              getIt.get<CompleteOnboardingUseCase>(),
              getIt.get<OnboardingRepo>(),
              profileRepo: getIt.get<ProfileRepo>(),
              isRecovery: isRecovery,
              recoveryNeedsAge: _parseBoolQuery(state, onboardingNeedsAgeQuery),
              recoveryNeedsInterests:
                  _parseBoolQuery(state, onboardingNeedsInterestsQuery),
            )..initialize(),
            child: OnboardingScreen(initialPageIndex: startPage),
          );
        },
      ),
      GoRoute(path: '/homeView', builder: (context, state) => const HomeView()),
      GoRoute(
        path: '/bookDetailsView/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final product = state.extra as ProductEntity?;
          return BookDetailsView(productId: id, productEntity: product);
        },
      ),
      GoRoute(
        path: '/searchView',
        builder: (context, state) => const SearchView(),
      ),
      GoRoute(
        path: kCartView,
        builder: (context, state) => const CartView(),
      ),
      GoRoute(
        path: kCheckoutView,
        builder: (context, state) {
          return BlocProvider(
            create: (_) => getIt.get<CheckoutCubit>(),
            child: const CheckoutView(),
          );
        },
      ),
      GoRoute(
        path: kOrdersView,
        redirect: (context, state) => _requireSignedIn(state),
        builder: (context, state) {
          return BlocProvider(
            create: (_) => getIt.get<OrdersListCubit>()..loadOrders(),
            child: const OrdersListView(),
          );
        },
      ),
      GoRoute(
        path: kOrderDetailView,
        redirect: (context, state) => _requireSignedIn(state),
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return BlocProvider(
            create: (_) => getIt.get<OrderDetailCubit>()..loadOrder(id),
            child: const OrderDetailView(),
          );
        },
      ),
      GoRoute(
        path: kProfileView,
        builder: (context, state) {
          return BlocProvider(
            create: (_) => getIt.get<ProfileCubit>()..loadProfile(),
            child: const ProfileView(),
          );
        },
      ),
      GoRoute(
        path: kAuthSignIn,
        builder: (context, state) {
          return BlocProvider(
            create: (_) => getIt.get<AuthCubit>(),
            child: const AuthSignInView(),
          );
        },
      ),
      GoRoute(
        path: kAuthSignUp,
        builder: (context, state) {
          return BlocProvider(
            create: (_) => getIt.get<AuthCubit>(),
            child: const AuthSignUpView(),
          );
        },
      ),
      GoRoute(
        path: kAuthResetPassword,
        builder: (context, state) {
          return BlocProvider(
            create: (_) => getIt.get<AuthCubit>(),
            child: const AuthPasswordResetView(),
          );
        },
      ),
    ],
  );
}

