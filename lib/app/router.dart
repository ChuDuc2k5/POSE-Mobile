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
import '../features/account/views/account_view.dart';
import '../features/appointment/views/appointment_detail_view.dart';
import '../features/appointment/views/my_appointments_view.dart';
import '../features/inquiry/models/inquiry.dart';
import '../features/inquiry/views/inquiries_view.dart';
import '../features/inquiry/views/inquiry_detail_view.dart';
import '../features/recent/views/recent_view.dart';
import '../features/saved/views/compare_view.dart';
import '../features/saved/views/saved_view.dart';
import '../features/messages/views/conversation_view.dart';
import '../features/messages/views/messages_view.dart';
import '../features/account/views/profile_edit_view.dart';
import '../features/account/views/change_password_view.dart';
import '../features/account/views/phone_verify_view.dart';
import '../features/account/views/delete_account_view.dart';
import '../features/account/views/privacy_view.dart';
import '../features/account/views/notification_settings_view.dart';
import '../features/account/views/support_view.dart';
import '../features/account/views/terms_view.dart';
import '../features/account/views/about_view.dart';
import '../features/assistant/views/assistant_view.dart';
import '../features/assistant/views/voice_view.dart';
import '../features/home/views/home_view.dart';
import '../features/home/views/user_home_view.dart';
import '../features/notifications/views/notifications_view.dart';
import '../features/property/models/property_filters.dart';
import '../features/property/views/property_detail_view.dart';
import '../features/search/views/results_view.dart';
import '../features/search/views/search_view.dart';
import '../features/shell/views/user_shell.dart';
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
    if (session.role == UserRole.sales &&
        location == AppRoutePaths.assistantVoice) {
      return AppRoutePaths.salesHome;
    }
    if (session.role == UserRole.sales &&
        (location.startsWith('/user/') ||
            location == AppRoutePaths.userHome ||
            location.startsWith('${AppRoutePaths.userHome}/') ||
            location == '/search' ||
            location == '/results' ||
            location.startsWith('/properties') ||
            location.startsWith(AppRoutePaths.conversations) ||
            location.startsWith(AppRoutePaths.appointments) ||
            location.startsWith(AppRoutePaths.saved) ||
            location == AppRoutePaths.recent ||
            location == AppRoutePaths.deleteAccount ||
            location.startsWith(AppRoutePaths.inquiries))) {
      return AppRoutePaths.salesHome;
    }
    if (session.role == UserRole.user && location == AppRoutePaths.salesHome) {
      return AppRoutePaths.userHome;
    }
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
  final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootNavigatorKey,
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
        path: AppRoutePaths.salesHome,
        builder: (_, _) => const HomeView(role: UserRole.sales),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.accountRoot,
        pageBuilder: (c, s) => _motionPage(c, s, const AccountView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.profile,
        pageBuilder: (c, s) => _motionPage(c, s, const ProfileEditView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.password,
        pageBuilder: (c, s) => _motionPage(c, s, const ChangePasswordView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.phone,
        pageBuilder: (c, s) => _motionPage(c, s, const PhoneVerifyView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.privacy,
        pageBuilder: (c, s) => _motionPage(c, s, const PrivacyView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.deleteAccount,
        pageBuilder: (c, s) => _motionPage(c, s, const DeleteAccountView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.accountNotifications,
        pageBuilder: (c, s) =>
            _motionPage(c, s, const NotificationSettingsView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.support,
        pageBuilder: (c, s) => _motionPage(c, s, const SupportView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.terms,
        pageBuilder: (c, s) => _motionPage(c, s, const TermsView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.about,
        pageBuilder: (c, s) => _motionPage(c, s, const AboutView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.assistantVoice,
        pageBuilder: (c, s) => _motionPage(c, s, const VoiceView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '${AppRoutePaths.conversations}/:id',
        pageBuilder: (c, s) =>
            _motionPage(c, s, ConversationView(id: s.pathParameters['id']!)),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.appointments,
        pageBuilder: (c, s) => _motionPage(c, s, const MyAppointmentsView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '${AppRoutePaths.appointments}/:id',
        pageBuilder: (c, s) => _motionPage(
          c,
          s,
          AppointmentDetailView(id: s.pathParameters['id']!),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.saved,
        pageBuilder: (c, s) => _motionPage(c, s, const SavedView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.compare,
        pageBuilder: (c, s) => _motionPage(
          c,
          s,
          CompareView(
            ids: (s.uri.queryParameters['ids'] ?? '')
                .split(',')
                .where((String id) => id.isNotEmpty)
                .toList(),
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.recent,
        pageBuilder: (c, s) => _motionPage(c, s, const RecentView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutePaths.inquiries,
        pageBuilder: (c, s) => _motionPage(c, s, const InquiriesView()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '${AppRoutePaths.inquiries}/:id',
        pageBuilder: (c, s) => _motionPage(
          c,
          s,
          InquiryDetailView(
            id: s.pathParameters['id']!,
            initial: s.extra is Inquiry ? s.extra as Inquiry : null,
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            UserShell(navigationShell: navigationShell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.userHome,
                builder: (_, _) => const UserHomeView(),
                routes: <RouteBase>[
                  GoRoute(path: 'search', pageBuilder: _searchPage),
                  GoRoute(path: 'results', pageBuilder: _resultsPage),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.notifications,
                builder: (_, _) => const NotificationsView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.assistant,
                builder: (_, _) => const AssistantView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.messages,
                builder: (_, _) => const MessagesView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.account,
                builder: (_, _) => const AccountView(),
              ),
            ],
          ),
        ],
      ),
      // The same two screens above the tabs, for pages opened from a listing.
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/search',
        pageBuilder: _searchPage,
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/results',
        pageBuilder: _resultsPage,
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/properties/:id',
        pageBuilder: (context, state) => _motionPage(
          context,
          state,
          PropertyDetailView(id: state.pathParameters['id']!),
        ),
      ),
    ],
  );
}

Page<void> _searchPage(BuildContext context, GoRouterState state) {
  final Object? query = state.extra;
  return _motionPage(
    context,
    state,
    SearchView(initialQuery: query is String ? query : null),
  );
}

Page<void> _resultsPage(BuildContext context, GoRouterState state) {
  final Object? filters = state.extra;
  return _motionPage(
    context,
    state,
    ResultsView(
      filters: filters is PropertyFilters ? filters : const PropertyFilters(),
    ),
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
