import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/pressable.dart';

class SupportFaqItem extends StatefulWidget {
  const SupportFaqItem({
    super.key,
    required this.question,
    required this.answer,
    required this.expanded,
    required this.onToggle,
  });

  final String question;
  final Widget answer;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  State<SupportFaqItem> createState() => _SupportFaqItemState();
}

class _SupportFaqItemState extends State<SupportFaqItem> {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: widget.question,
      expanded: widget.expanded,
      onTap: widget.onToggle,
      child: FocusableActionDetector(
        onFocusChange: (bool value) => setState(() => _focused = value),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onToggle();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Pressable(
            onPressedStateChanged: (bool value) =>
                setState(() => _pressed = value),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Column(
                children: <Widget>[
                  ExcludeSemantics(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onToggle,
                      child: AnimatedContainer(
                        duration: AppMotion.duration(context, AppMotion.fast),
                        color: _focused || _hovered || _pressed
                            ? AppColors.stone
                            : AppColors.surface,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                widget.question,
                                style: AppTextStyles.label,
                              ),
                            ),
                            AnimatedRotation(
                              turns: widget.expanded ? .5 : 0,
                              duration: AppMotion.duration(
                                context,
                                AppMotion.fast,
                              ),
                              child: const Icon(
                                LucideIcons.chevronDown,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: AppMotion.duration(context, AppMotion.medium),
                    curve: AppMotion.standard,
                    child: widget.expanded
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: widget.answer,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
