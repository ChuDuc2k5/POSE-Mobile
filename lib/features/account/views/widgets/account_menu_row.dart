import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/link_button.dart';

class AccountMenuRow extends StatefulWidget {
  const AccountMenuRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onPressed;

  @override
  State<AccountMenuRow> createState() => _AccountMenuRowState();
}

class _AccountMenuRowState extends State<AccountMenuRow> {
  bool _hovered = false;

  @override
  void didUpdateWidget(covariant AccountMenuRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onPressed == null && _hovered) {
      _hovered = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onPressed != null;
    final bool moving = _hovered && !AppMotion.reduced(context);
    return HoverLift(
      enabled: enabled,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.subtitle == null
            ? widget.title
            : '${widget.title}, ${widget.subtitle}',
        onTap: enabled ? widget.onPressed : null,
        child: MouseRegion(
          onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
          onExit: enabled ? (_) => setState(() => _hovered = false) : null,
          child: ExcludeSemantics(
            child: LinkButton(
              onPressed: widget.onPressed,
              style: ButtonStyle(
                minimumSize: const WidgetStatePropertyAll(Size.fromHeight(64)),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 12),
                ),
                alignment: Alignment.centerLeft,
                foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
                overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              child: Row(
                children: <Widget>[
                  AnimatedContainer(
                    duration: AppMotion.duration(context, AppMotion.fast),
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _hovered ? AppColors.accentSoft : AppColors.stone,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.icon,
                      size: 19,
                      color: _hovered ? AppColors.accent : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.title,
                          style: AppTextStyles.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.subtitle != null)
                          Text(
                            widget.subtitle!,
                            style: AppTextStyles.caption,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: AppMotion.duration(context, AppMotion.fast),
                    transform: Matrix4.translationValues(moving ? 3 : 0, 0, 0),
                    child: const Icon(
                      LucideIcons.chevronRight,
                      color: AppColors.muted,
                    ),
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
