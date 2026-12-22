import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/bottom_nav.dart';

class UserShell extends StatelessWidget {
  const UserShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final int index = navigationShell.currentIndex;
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
        bottomNavigationBar: BottomNav(
          index: index,
          onSelected: (int value) {
            navigationShell.goBranch(value, initialLocation: value == index);
          },
        ),
      ),
    );
  }
}
