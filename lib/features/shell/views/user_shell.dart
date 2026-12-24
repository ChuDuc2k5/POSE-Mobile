import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'widgets/bottom_nav.dart';
import '../../assistant/controllers/chat_controller.dart';
import '../../../core/theme/app_motion.dart';

class UserShell extends StatelessWidget {
  const UserShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final int index = navigationShell.currentIndex;
    final bool hideNav =
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
        (index == 2 && context.watch<ChatController>().messages.isNotEmpty);
    return PopScope<Object?>(
      canPop: index == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && index != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: IgnorePointer(
          ignoring: hideNav,
          child: AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.medium),
            transitionBuilder: (child, animation) {
              final Animation<Offset> slide = Tween<Offset>(
                begin: const Offset(0, .18),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: hideNav
                // Keeps the page clear of the phone's own navigation strip.
                ? SizedBox(
                    key: const ValueKey<String>('hidden-nav'),
                    height: MediaQuery.paddingOf(context).bottom,
                  )
                : BottomNav(
                    key: const ValueKey<String>('visible-nav'),
                    index: index,
                    onSelected: (int value) => navigationShell.goBranch(
                      value,
                      initialLocation: value == index,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
