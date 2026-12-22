import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

class ZoomEntrance extends StatefulWidget {
  const ZoomEntrance({super.key, required this.child});

  final Widget child;

  @override
  State<ZoomEntrance> createState() => _ZoomEntranceState();
}

class _ZoomEntranceState extends State<ZoomEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.photoZoom,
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
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (_, Widget? child) => Transform.scale(
          scale: Tween<double>(
            begin: 1.08,
            end: 1,
          ).transform(_controller.value),
          child: child,
        ),
      ),
    );
  }
}
