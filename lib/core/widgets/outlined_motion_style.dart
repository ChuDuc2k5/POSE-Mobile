import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

ButtonStyle outlinedMotionStyle({
  required Color idleBorderColor,
  OutlinedBorder shape = const RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  ),
  EdgeInsetsGeometry? padding,
}) {
  return ButtonStyle(
    padding: padding == null ? null : WidgetStatePropertyAll(padding),
    foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
    backgroundColor: WidgetStateProperty.resolveWith<Color?>((
      Set<WidgetState> states,
    ) {
      if (states.contains(WidgetState.pressed)) {
        return AppColors.stone;
      }
      if (states.contains(WidgetState.hovered) ||
          states.contains(WidgetState.focused)) {
        return Color.lerp(AppColors.surface, AppColors.stone, .5);
      }
      return AppColors.surface;
    }),
    side: WidgetStateProperty.resolveWith<BorderSide?>((
      Set<WidgetState> states,
    ) {
      return BorderSide(
        color: states.contains(WidgetState.pressed)
            ? AppColors.ink
            : idleBorderColor,
      );
    }),
    shape: WidgetStatePropertyAll(shape),
  );
}
