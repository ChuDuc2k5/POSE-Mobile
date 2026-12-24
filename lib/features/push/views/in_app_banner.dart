import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/motion_icon_button.dart';
import '../../../core/widgets/pressable.dart';
import '../controllers/push_controller.dart';
import '../models/push_message.dart';

class InAppBanner extends StatefulWidget {
  const InAppBanner({super.key, required this.controller, required this.child});

  final PushController controller;
  final Widget child;

  @override
  State<InAppBanner> createState() => _InAppBannerState();
}

class _InAppBannerState extends State<InAppBanner> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.controller.setScreenReaderActive(
      MediaQuery.accessibleNavigationOf(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (BuildContext context, Widget? child) {
        final PushMessage? message = widget.controller.banner;
        return Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle(
            style: AppTextStyles.body,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                child!,
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 12,
                  left: 12,
                  right: 12,
                  child: IgnorePointer(
                    ignoring: message == null,
                    child: AnimatedSwitcher(
                      duration: AppMotion.duration(context, AppMotion.message),
                      transitionBuilder:
                          (Widget child, Animation<double> animation) {
                            return SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, -.2),
                                end: Offset.zero,
                              ).animate(animation),
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            );
                          },
                      child: message == null
                          ? const SizedBox.shrink(
                              key: ValueKey<String>('empty'),
                            )
                          : _BannerCard(
                              key: ValueKey<String>(
                                '${message.title}:${message.body}:${message.data}',
                              ),
                              message: message,
                              onClose: widget.controller.dismissBanner,
                              onOpen: widget.controller.openBanner,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    super.key,
    required this.message,
    required this.onClose,
    required this.onOpen,
  });

  final PushMessage message;
  final VoidCallback onClose;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      button: true,
      liveRegion: true,
      label: '${message.title}. ${message.body}',
      onTap: onOpen,
      child: GestureDetector(
        onTap: onOpen,
        onVerticalDragEnd: (DragEndDetails details) {
          if ((details.primaryVelocity ?? 0) < -100) onClose();
        },
        child: Pressable(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              child: Row(
                children: <Widget>[
                  ExcludeSemantics(child: _BannerIcon(message: message)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            message.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            message.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body,
                          ),
                        ],
                      ),
                    ),
                  ),
                  MotionIconButton(
                    icon: LucideIcons.x,
                    label: 'Đóng thông báo',
                    onPressed: onClose,
                    size: 44,
                    showTooltip: false,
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

class _BannerIcon extends StatelessWidget {
  const _BannerIcon({required this.message});

  final PushMessage message;

  @override
  Widget build(BuildContext context) {
    final String screen = message.data['screen'] is String
        ? message.data['screen'] as String
        : '';
    if (screen == 'conversation') {
      final String letter = _initials(message.title);
      return CircleAvatar(
        radius: 20,
        backgroundColor: AppColors.stone,
        foregroundColor: AppColors.ink,
        child: Text(letter, style: AppTextStyles.label),
      );
    }
    final IconData icon = switch (screen) {
      'appointment' => LucideIcons.calendarCheck,
      'inquiry' => LucideIcons.headset,
      'property' => LucideIcons.building2,
      'lead' => LucideIcons.shieldCheck,
      _ => LucideIcons.bell,
    };
    final bool accent = screen == 'appointment';
    return CircleAvatar(
      radius: 20,
      backgroundColor: accent ? AppColors.accentSoft : AppColors.stone,
      foregroundColor: accent ? AppColors.accent : AppColors.ink,
      child: Icon(icon, size: 21),
    );
  }

  String _initials(String value) {
    final List<String> words = value.trim().split(RegExp(r'\s+'))
      ..removeWhere((String word) => word.isEmpty);
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first.characters.first.toUpperCase();
    return '${words.first.characters.first}${words.last.characters.first}'
        .toUpperCase();
  }
}
