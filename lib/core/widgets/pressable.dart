import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.onPressedStateChanged,
  });

  final Widget child;
  final bool enabled;
  final ValueChanged<bool>? onPressedStateChanged;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;
  Offset? _downPosition;
  bool _notificationScheduled = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) {
      return;
    }
    setState(() => _pressed = value);
    widget.onPressedStateChanged?.call(value);
  }

  void _pointerDown(PointerDownEvent event) {
    _downPosition = event.position;
    _setPressed(true);
  }

  void _pointerMove(PointerMoveEvent event) {
    final Offset? downPosition = _downPosition;
    if (!_pressed || downPosition == null) {
      return;
    }
    if ((event.position - downPosition).distance > kTouchSlop) {
      _setPressed(false);
    }
  }

  void _pointerUp(PointerEvent event) {
    _downPosition = null;
    _setPressed(false);
  }

  @override
  void didUpdateWidget(covariant Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
      if (!_notificationScheduled) {
        _notificationScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _notificationScheduled = false;
          if (mounted) {
            widget.onPressedStateChanged?.call(false);
          }
        });
      }
    }
    if (!widget.enabled) {
      _downPosition = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool reduced = AppMotion.reduced(context);
    return Listener(
      onPointerDown: widget.enabled ? _pointerDown : null,
      onPointerMove: widget.enabled ? _pointerMove : null,
      onPointerUp: widget.enabled ? _pointerUp : null,
      onPointerCancel: widget.enabled ? _pointerUp : null,
      child: AnimatedScale(
        scale: _pressed && !reduced ? .97 : 1,
        duration: AppMotion.duration(
          context,
          _pressed ? AppMotion.press : AppMotion.release,
        ),
        curve: AppMotion.standard,
        child: widget.child,
      ),
    );
  }
}
