import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

class Entrance extends StatefulWidget {
  const Entrance({
    super.key,
    required this.child,
    this.index = 0,
    this.pop = false,
  });

  final Widget child;
  final int index;
  final bool pop;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  static const int _maxStaggerIndex = 5;

  late final Duration _delay =
      AppMotion.stagger * widget.index.clamp(0, _maxStaggerIndex);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _delay + AppMotion.entrance,
  );
  late final CurvedAnimation _progress = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _delay.inMilliseconds / (_delay + AppMotion.entrance).inMilliseconds,
      1,
      curve: widget.pop ? AppMotion.pop : AppMotion.standard,
    ),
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
        final double visible = _progress.value.clamp(0.0, 1.0).toDouble();
        final double scale = widget.pop
            ? Tween<double>(begin: .8, end: 1).transform(_progress.value)
            : 1;
        final double y = widget.pop ? 0 : 16 * (1 - visible);
        return Opacity(
          opacity: visible,
          child: Transform.translate(
            offset: Offset(0, y),
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }
}
