import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../core/network/api_exception.dart';
import '../core/router/app_routes.dart';
import '../core/router/auth_navigation.dart';
import '../core/theme/app_motion.dart';
import '../features/auth/controllers/forgot_password_controller.dart';
import '../features/auth/controllers/session_controller.dart';
import '../features/auth/controllers/sign_in_controller.dart';
import '../features/auth/controllers/sign_up_controller.dart';
import '../features/auth/controllers/social_auth_controller.dart';
import '../features/auth/controllers/verify_email_controller.dart';
import '../features/auth/models/role.dart';
import '../features/auth/views/account_blocked_view.dart';
import '../features/auth/views/admin_on_web_view.dart';
import '../features/auth/views/forgot_password_view.dart';
import '../features/auth/views/offline_view.dart';
import '../features/auth/views/sign_in_view.dart';
import '../features/auth/views/sign_up_view.dart';
import '../features/auth/views/splash_view.dart';
import '../features/auth/views/verify_email_view.dart';
import '../features/auth/views/welcome_view.dart';
import '../features/home/views/home_view.dart';
import 'dependencies.dart';

String? sessionRedirect(SessionController session, String location) {
  final bool authRoute =
      location == AppRoutePaths.welcome || location.startsWith('/auth/');
  if (!session.ready) {
    return location == AppRoutePaths.splash ? null : AppRoutePaths.splash;
  }
  if (session.status == SessionStatus.offline) {
    return location == AppRoutePaths.offline ? null : AppRoutePaths.offline;
  }
  if (session.status == SessionStatus.signedOut) {
    if (session.failure == ApiFailureKind.forbiddenDisabled) {
      return location == AppRoutePaths.accountBlocked
          ? null
          : AppRoutePaths.accountBlocked;
    }
    if (session.failure == ApiFailureKind.forbiddenAdmin) {
      return location == AppRoutePaths.adminOnWeb
          ? null
          : AppRoutePaths.adminOnWeb;
    }
    if (session.reason != null && session.reason!.isNotEmpty) {
      return location == AppRoutePaths.signIn ? null : AppRoutePaths.signIn;
    }
    return authRoute ? null : AppRoutePaths.welcome;
  }
  if (session.status == SessionStatus.signedIn) {
    if (authRoute ||
        location == AppRoutePaths.offline ||
        location == AppRoutePaths.splash ||
        location == AppRoutePaths.accountBlocked ||
        location == AppRoutePaths.adminOnWeb) {
      return session.role == UserRole.sales
          ? AppRoutePaths.salesHome
          : AppRoutePaths.userHome;
    }
    if (location == AppRoutePaths.userHome && session.role != UserRole.user) {
      return AppRoutePaths.salesHome;
    }
    if (location == AppRoutePaths.salesHome && session.role != UserRole.sales) {
      return AppRoutePaths.userHome;
    }
  }
  return null;
}

GoRouter createRouter(AppDependencies dependencies) {
  final SessionController session = dependencies.sessions;
  return GoRouter(
    initialLocation: AppRoutePaths.splash,
    refreshListenable: session,
    redirect: (_, state) => sessionRedirect(session, state.uri.path),
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutePaths.splash,
        builder: (_, _) => const SplashView(),
      ),
      GoRoute(
        path: AppRoutePaths.offline,
        builder: (_, _) => OfflineView(onRetry: session.retry),
      ),
      GoRoute(
        path: AppRoutePaths.welcome,
        pageBuilder: (context, state) => _motionPage(
          context,
          state,
          const WelcomeView(),
          direction: _navigationExtra(state)?.direction,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.signIn,
        pageBuilder: (context, state) => _motionPage(
          context,
          state,
          _authProviders(
            dependencies,
            SignInView(initialSignUp: _navigationExtra(state)?.initialSignUp),
          ),
          crossFade: _navigationExtra(state)?.initialSignUp != null,
          direction: _navigationExtra(state)?.direction,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.signUp,
        pageBuilder: (context, state) => _motionPage(
          context,
          state,
          _authProviders(
            dependencies,
            SignUpView(initialSignUp: _navigationExtra(state)?.initialSignUp),
          ),
          crossFade: _navigationExtra(state)?.initialSignUp != null,
          direction: _navigationExtra(state)?.direction,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.forgotPassword,
        pageBuilder: (context, state) => _motionPage(
          context,
          state,
          ChangeNotifierProvider(
            create: (_) => ForgotPasswordController(dependencies.auth),
            child: const ForgotPasswordView(),
          ),
          direction: _navigationExtra(state)?.direction,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.verifyEmail,
        pageBuilder: (context, state) {
          final String email = _navigationExtra(state)?.email ?? '';
          return _motionPage(
            context,
            state,
            ChangeNotifierProvider(
              create: (_) => VerifyEmailController(
                dependencies.auth,
                dependencies.emailInbox,
              )..start(email),
              child: const VerifyEmailView(),
            ),
            direction: _navigationExtra(state)?.direction,
          );
        },
      ),
      GoRoute(
        path: AppRoutePaths.accountBlocked,
        builder: (_, _) => const AccountBlockedView(),
      ),
      GoRoute(
        path: AppRoutePaths.adminOnWeb,
        builder: (_, _) => const AdminOnWebView(),
      ),
      GoRoute(
        path: AppRoutePaths.userHome,
        builder: (_, _) => const HomeView(role: UserRole.user),
      ),
      GoRoute(
        path: AppRoutePaths.salesHome,
        builder: (_, _) => const HomeView(role: UserRole.sales),
      ),
    ],
  );
}

Widget _authProviders(AppDependencies dependencies, Widget child) {
  return MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider(
        create: (_) => SocialAuthController(
          dependencies.sessions,
          dependencies.google,
          dependencies.facebook,
        ),
      ),
      if (child is SignInView)
        ChangeNotifierProvider(
          create: (_) =>
              SignInController(dependencies.auth, dependencies.sessions),
        ),
      if (child is SignUpView)
        ChangeNotifierProvider(
          create: (_) => SignUpController(dependencies.auth),
        ),
    ],
    child: child,
  );
}

Page<void> _motionPage(
  BuildContext context,
  GoRouterState state,
  Widget child, {
  bool crossFade = false,
  AuthPageDirection? direction,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.duration(context, AppMotion.medium),
    reverseTransitionDuration: AppMotion.duration(context, AppMotion.medium),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final Animation<double> fade = CurvedAnimation(
        parent: animation,
        curve: AppMotion.standard,
      );
      if (crossFade) {
        return FadeTransition(opacity: fade, child: child);
      }
      return FadeTransition(
        opacity: fade,
        child: AnimatedBuilder(
          animation: fade,
          child: child,
          builder: (_, Widget? child) => Transform.translate(
            offset: Offset(
              (direction == AuthPageDirection.back ? -12 : 12) *
                  (1 - fade.value),
              0,
            ),
            child: child,
          ),
        ),
      );
    },
  );
}

AuthNavigationExtra? _navigationExtra(GoRouterState state) {
  return state.extra is AuthNavigationExtra
      ? state.extra! as AuthNavigationExtra
      : null;
}
