import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

class SegmentedTabs extends StatefulWidget {
  const SegmentedTabs({
    super.key,
    required this.signUp,
    required this.onChanged,
    this.initialSignUp,
  });

  final bool signUp;
  final ValueChanged<bool> onChanged;
  final bool? initialSignUp;

  @override
  State<SegmentedTabs> createState() => _SegmentedTabsState();
}

class _SegmentedTabsState extends State<SegmentedTabs> {
  late bool _visualSignUp = widget.initialSignUp ?? widget.signUp;

  @override
  void initState() {
    super.initState();
    if (_visualSignUp != widget.signUp) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _visualSignUp = widget.signUp);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant SegmentedTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.signUp != oldWidget.signUp && widget.initialSignUp == null) {
      setState(() => _visualSignUp = widget.signUp);
    }
  }

  void _change(bool value) {
    if (value == widget.signUp) {
      return;
    }
    HapticFeedback.selectionClick();
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.stone,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: <Widget>[
          AnimatedAlign(
            alignment: _visualSignUp
                ? Alignment.centerRight
                : Alignment.centerLeft,
            duration: AppMotion.duration(context, AppMotion.medium),
            curve: AppMotion.standard,
            child: FractionallySizedBox(
              widthFactor: .5,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.deep,
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: <Widget>[_tab('Đăng nhập', false), _tab('Đăng ký', true)],
          ),
        ],
      ),
    );
  }

  Widget _tab(String text, bool value) {
    final bool active = _visualSignUp == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _change(value),
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: AppMotion.duration(context, AppMotion.fast),
              curve: AppMotion.standard,
              style: TextStyle(
                color: active ? Colors.white : AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              child: Text(text, maxLines: 1),
            ),
          ),
        ),
      ),
    );
  }
}
