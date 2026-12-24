import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';

class BottomNav extends StatelessWidget {
  static const double barHeight = 64;
  static const double raise = 22;

  const BottomNav({
    super.key,
    required this.index,
    required this.onSelected,
    this.badges = const <int, int?>{},
  });

  final int index;
  final ValueChanged<int> onSelected;
  final Map<int, int?> badges;

  @override
  Widget build(BuildContext context) {
    final double bottom = MediaQuery.paddingOf(context).bottom;
    return SizedBox(
      height: barHeight + raise + bottom,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            top: raise,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.line, width: .7),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottom),
                child: Row(
                  children: <Widget>[
                    _item(0, LucideIcons.house, 'Trang chủ'),
                    _item(1, LucideIcons.bell, 'Thông báo'),
                    const Expanded(child: SizedBox.expand()),
                    _item(3, LucideIcons.messageCircle, 'Tin nhắn'),
                    _item(4, LucideIcons.userRound, 'Tài khoản'),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Center(child: _assistantButton()),
          ),
        ],
      ),
    );
  }

  Widget _item(int itemIndex, IconData icon, String label) {
    return Expanded(
      child: _NavItem(
        key: ValueKey<String>('bottom-nav-item-$itemIndex'),
        index: itemIndex,
        active: index == itemIndex,
        icon: icon,
        label: label,
        onSelected: onSelected,
        badge: badges[itemIndex],
      ),
    );
  }

  Widget _assistantButton() {
    return _NavItem(
      key: const ValueKey<String>('bottom-nav-item-2'),
      index: 2,
      active: index == 2,
      icon: LucideIcons.sparkles,
      label: 'Trợ lý AI',
      onSelected: onSelected,
      assistant: true,
      badge: badges[2],
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    super.key,
    required this.index,
    required this.active,
    required this.icon,
    required this.label,
    required this.onSelected,
    this.assistant = false,
    this.badge,
  });

  final int index;
  final bool active;
  final IconData icon;
  final String label;
  final ValueChanged<int> onSelected;
  final bool assistant;
  final int? badge;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  void _activate() {
    HapticFeedback.selectionClick();
    widget.onSelected(widget.index);
  }

  Map<Type, Action<Intent>> get _actions => <Type, Action<Intent>>{
    ActivateIntent: CallbackAction<ActivateIntent>(
      onInvoke: (_) {
        _activate();
        return null;
      },
    ),
  };

  @override
  Widget build(BuildContext context) {
    final Widget content = widget.assistant
        ? _assistantContent(context)
        : _regularContent(context);
    return Semantics(
      button: true,
      selected: widget.active,
      label: _semanticLabel,
      onTap: _activate,
      child: FocusableActionDetector(
        actions: _actions,
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: ExcludeSemantics(child: content),
        ),
      ),
    );
  }

  String get _semanticLabel {
    final int? value = widget.badge;
    if (value == null || value <= 0) return widget.label;
    return '${widget.label}, ${value > 9 ? '9+' : value} chưa đọc';
  }

  Widget _gesture({required Widget child}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _activate,
      child: child,
    );
  }

  Widget _regularContent(BuildContext context) {
    final bool reduced = AppMotion.reduced(context);
    return _gesture(
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        height: 64,
        decoration: BoxDecoration(
          border: _focused
              ? Border.all(color: AppColors.accent, width: 2)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                AnimatedScale(
                  scale: _pressed && !reduced
                      ? .92
                      : (_hovered && !reduced ? 1.08 : 1),
                  duration: AppMotion.duration(context, AppMotion.press),
                  child: Icon(
                    widget.icon,
                    size: 20,
                    color: _hovered || widget.active
                        ? AppColors.accent
                        : AppColors.muted,
                  ),
                ),
                if (widget.badge != null && widget.badge! > 0)
                  Positioned(left: 14, top: -9, child: _badge(widget.badge!)),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              widget.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: _hovered || widget.active
                    ? AppColors.accent
                    : AppColors.muted,
                fontWeight: widget.active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: AppMotion.duration(context, AppMotion.fast),
              width: widget.active ? 4 : 0,
              height: 4,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _assistantContent(BuildContext context) {
    final bool reduced = AppMotion.reduced(context);
    return _gesture(
      child: AnimatedScale(
        scale: _pressed && !reduced ? .96 : (_hovered && !reduced ? 1.02 : 1),
        duration: AppMotion.duration(context, AppMotion.fast),
        child: Container(
          width: 72,
          height: 86,
          decoration: _focused
              ? BoxDecoration(
                  border: Border.all(color: AppColors.accent, width: 2),
                )
              : null,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: <Widget>[
              AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.fast),
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _hovered ? AppColors.deep : AppColors.ink,
                  border: Border.all(color: AppColors.surface, width: 4),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: const Color(0x22000000),
                      blurRadius: _hovered ? 16 : 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(widget.icon, color: AppColors.onDark, size: 24),
              ),
              Positioned(
                top: 64,
                child: Text(
                  widget.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    color: widget.active ? AppColors.accent : AppColors.muted,
                    fontWeight: widget.active
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
              if (widget.badge != null && widget.badge! > 0)
                Positioned(right: 0, top: 3, child: _badge(widget.badge!)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(int value) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.accent,
        shape: BoxShape.circle,
      ),
      child: Text(
        value > 9 ? '9+' : '$value',
        style: const TextStyle(
          color: AppColors.onDark,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
