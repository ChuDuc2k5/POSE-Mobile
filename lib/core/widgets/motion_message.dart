import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

class MotionMessage extends StatefulWidget {
  const MotionMessage({
    super.key,
    required this.child,
    this.trigger,
    this.shake = false,
  });

  final Widget child;
  final Object? trigger;
  final bool shake;

  @override
  State<MotionMessage> createState() => _MotionMessageState();
}

class _MotionMessageState extends State<MotionMessage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.message,
  );
  late final CurvedAnimation _progress = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.standard,
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant MotionMessage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) {
      if (AppMotion.reduced(context)) {
        _controller.value = 1;
      } else {
        _controller
          ..reset()
          ..forward();
      }
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (_, Widget? child) {
        final double shake = widget.shake && !AppMotion.reduced(context)
            ? math.sin(_controller.value * math.pi * 3) *
                  6 *
                  (1 - _progress.value)
            : 0;
        return Transform.translate(
          offset: Offset(shake, 0),
          child: FadeTransition(
            opacity: _progress,
            child: SizeTransition(
              sizeFactor: _progress,
              alignment: Alignment.topLeft,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
