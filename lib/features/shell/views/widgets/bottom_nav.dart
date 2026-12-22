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
      // The raised part belongs to the box, otherwise it would not get taps.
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
    final bool active = index == itemIndex;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: InkWell(
          onTap: () => _select(itemIndex),
          child: SizedBox(
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  icon,
                  size: 20,
                  color: active ? AppColors.accent : AppColors.muted,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: active ? AppColors.accent : AppColors.muted,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedContainer(
                  duration: AppMotion.fast,
                  width: active ? 4 : 0,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _assistantButton() {
    final bool active = index == 2;
    final int? badge = badges[2];
    return Semantics(
      button: true,
      selected: active,
      label: 'Trợ lý AI',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(2),
        child: SizedBox(
          width: 72,
          height: 86,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: <Widget>[
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.ink,
                  border: Border.all(color: AppColors.surface, width: 4),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: active
                        ? Border.all(color: AppColors.accent, width: 2)
                        : null,
                  ),
                  child: const Icon(
                    LucideIcons.sparkles,
                    color: AppColors.onDark,
                    size: 24,
                  ),
                ),
              ),
              Positioned(
                top: 64,
                child: Text(
                  'Trợ lý AI',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    color: active ? AppColors.accent : AppColors.muted,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (badge != null)
                Positioned(right: 0, top: 3, child: _badge(badge)),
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

  void _select(int itemIndex) {
    HapticFeedback.selectionClick();
    onSelected(itemIndex);
  }
}
