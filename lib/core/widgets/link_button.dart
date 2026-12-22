import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import 'pressable.dart';

enum LinkArrowDirection { left, right }

class LinkButton extends StatefulWidget {
  const LinkButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final ButtonStyle? style;

  @override
  State<LinkButton> createState() => _LinkButtonState();
}

class _LinkButtonState extends State<LinkButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      enabled: widget.onPressed != null,
      onPressedStateChanged: (bool value) => setState(() => _pressed = value),
      child: AnimatedOpacity(
        opacity: _pressed ? .55 : 1,
        duration: AppMotion.duration(context, AppMotion.press),
        child: _LinkMotionScope(
          pressed: _pressed,
          child: TextButton(
            onPressed: widget.onPressed,
            style: widget.style,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class MotionLinkArrow extends StatelessWidget {
  const MotionLinkArrow({super.key, required this.direction, this.size = 16});

  final LinkArrowDirection direction;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bool pressed =
        context
            .dependOnInheritedWidgetOfExactType<_LinkMotionScope>()
            ?.pressed ??
        false;
    final double amount = direction == LinkArrowDirection.left ? -3 : 3;
    return AnimatedContainer(
      duration: AppMotion.duration(context, AppMotion.press),
      curve: AppMotion.standard,
      transform: Matrix4.translationValues(pressed ? amount : 0, 0, 0),
      child: Icon(
        direction == LinkArrowDirection.left
            ? LucideIcons.arrowLeft
            : LucideIcons.arrowRight,
        size: size,
      ),
    );
  }
}

class _LinkMotionScope extends InheritedWidget {
  const _LinkMotionScope({required this.pressed, required super.child});

  final bool pressed;

  @override
  bool updateShouldNotify(_LinkMotionScope oldWidget) {
    return pressed != oldWidget.pressed;
  }
}
