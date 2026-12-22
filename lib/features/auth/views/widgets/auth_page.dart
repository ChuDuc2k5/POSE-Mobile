import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.child,
    required this.onBack,
    this.busy = false,
  });

  final Widget child;
  final bool busy;

  /// Runs when the system back button or gesture is used.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && !busy) {
          onBack();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              16,
              AppSpacing.page,
              28,
            ),
            child: _AuthPageScope(busy: busy, child: child),
          ),
        ),
      ),
    );
  }
}

class AuthBusyDimmed extends StatelessWidget {
  const AuthBusyDimmed({super.key, required this.child, this.active = false});

  final Widget child;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final bool busy =
        context.dependOnInheritedWidgetOfExactType<_AuthPageScope>()?.busy ??
        false;
    return Opacity(opacity: busy && !active ? .45 : 1, child: child);
  }
}

class _AuthPageScope extends InheritedWidget {
  const _AuthPageScope({required this.busy, required super.child});

  final bool busy;

  @override
  bool updateShouldNotify(_AuthPageScope oldWidget) => busy != oldWidget.busy;
}
