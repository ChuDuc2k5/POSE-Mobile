import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';

class SwipeAction {
  const SwipeAction({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;
}

/// Slides [child] to the left to reveal the buttons lying behind it.
class SwipeActions extends StatefulWidget {
  const SwipeActions({
    super.key,
    required this.open,
    required this.onOpenChanged,
    required this.actions,
    required this.child,
  });

  static const double actionWidth = 80;

  final bool open;
  final ValueChanged<bool> onOpenChanged;
  final List<SwipeAction> actions;
  final Widget child;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions> {
  double? _drag;

  double get _width => widget.actions.length * SwipeActions.actionWidth;
  double get _rest => widget.open ? _width : 0;

  void _end(double velocity) {
    final double position = _drag ?? _rest;
    final bool open = velocity.abs() > 300
        ? velocity < 0
        : position > _width / 2;
    setState(() => _drag = null);
    if (open != widget.open) widget.onOpenChanged(open);
  }

  @override
  Widget build(BuildContext context) {
    final double offset = _drag ?? _rest;
    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragUpdate: (DragUpdateDetails details) => setState(() {
        _drag = ((_drag ?? _rest) - details.delta.dx).clamp(0, _width);
      }),
      onHorizontalDragEnd: (DragEndDetails details) =>
          _end(details.primaryVelocity ?? 0),
      onHorizontalDragCancel: () => setState(() => _drag = null),
      child: ClipRect(
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final SwipeAction action in widget.actions)
                    _SwipeButton(action: action),
                ],
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: offset),
              duration: _drag != null
                  ? Duration.zero
                  : AppMotion.duration(context, AppMotion.fast),
              curve: AppMotion.standard,
              builder: (_, double value, Widget? child) =>
                  Transform.translate(offset: Offset(-value, 0), child: child),
              child: widget.child,
            ),
          ],
        ),
      ),
    );
  }
}

class _SwipeButton extends StatelessWidget {
  const _SwipeButton({required this.action});

  final SwipeAction action;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: SwipeActions.actionWidth,
      child: Material(
        color: action.color,
        child: InkWell(
          onTap: action.onPressed,
          child: Center(
            child: Text(
              action.label,
              maxLines: 1,
              style: AppTextStyles.label.copyWith(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
