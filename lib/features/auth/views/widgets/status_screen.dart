import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/entrance.dart';
import 'brand_tile.dart';
import 'round_back_button.dart';

class StatusScreen extends StatelessWidget {
  const StatusScreen({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.tertiary,
    this.iconBackground = AppColors.accentSoft,
    this.iconColor = AppColors.accent,
    this.showBackButton = false,
    this.onBack,
  });

  final IconData icon;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Widget? tertiary;
  final Color iconBackground;
  final Color iconColor;
  final bool showBackButton;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: onBack == null,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          onBack?.call();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 48).clamp(
                      0,
                      double.infinity,
                    ),
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      children: <Widget>[
                        if (showBackButton)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: RoundBackButton(onPressed: onBack),
                          ),
                        Expanded(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Entrance(
                                  pop: true,
                                  child: Container(
                                    width: 104,
                                    height: 104,
                                    decoration: BoxDecoration(
                                      color: iconBackground,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      icon,
                                      color: iconColor,
                                      size: 42,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Entrance(
                                  index: 1,
                                  child: Text(
                                    title,
                                    style: AppTextStyles.heading,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Entrance(
                                  index: 2,
                                  child: Text(
                                    message,
                                    style: AppTextStyles.body,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Entrance(
                          index: 3,
                          child: PrimaryButton(
                            label: primaryLabel,
                            onPressed: onPrimary,
                          ),
                        ),
                        if (secondaryLabel != null) ...<Widget>[
                          const SizedBox(height: 10),
                          Entrance(
                            index: 4,
                            child: SecondaryButton(
                              label: secondaryLabel!,
                              onPressed: onSecondary,
                            ),
                          ),
                        ],
                        if (tertiary != null) ...<Widget>[
                          const SizedBox(height: 8),
                          Entrance(index: 5, child: tertiary!),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class SocialProcessingScreen extends StatelessWidget {
  const SocialProcessingScreen({super.key, required this.provider});

  final String provider;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SvgPicture.asset(
                      provider == 'Google'
                          ? 'assets/images/google_logo.svg'
                          : 'assets/images/facebook_logo.svg',
                      width: 44,
                      height: 44,
                    ),
                    const SizedBox(width: 12),
                    const _AnimatedEllipsis(),
                    const SizedBox(width: 12),
                    const BrandTile(),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  provider == 'Google'
                      ? 'Đang đăng nhập bằng Google…'
                      : 'Đang đăng nhập bằng Facebook…',
                  style: AppTextStyles.label,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Vui lòng giữ ứng dụng mở trong giây lát.',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedEllipsis extends StatefulWidget {
  const _AnimatedEllipsis();

  @override
  State<_AnimatedEllipsis> createState() => _AnimatedEllipsisState();
}

class _AnimatedEllipsisState extends State<_AnimatedEllipsis>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => Opacity(
        opacity: .35 + (_controller.value * .65),
        child: const Text('…', style: AppTextStyles.heading),
      ),
    );
  }
}

class SocialSuccessScreen extends StatelessWidget {
  const SocialSuccessScreen({
    super.key,
    required this.provider,
    required this.name,
    required this.email,
  });

  final String provider;
  final String name;
  final String email;

  String get initials {
    final List<String> words = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((String word) => word.isEmpty);
    return words.isEmpty
        ? 'T'
        : words
              .take(2)
              .map((String word) => word.characters.first.toUpperCase())
              .join();
  }

  @override
  Widget build(BuildContext context) {
    final String logo = provider == 'Google'
        ? 'assets/images/google_logo.svg'
        : 'assets/images/facebook_logo.svg';
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Entrance(
                pop: true,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.stone,
                      child: Text(initials, style: AppTextStyles.heading),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 24,
                        height: 24,
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                        ),
                        child: SvgPicture.asset(logo),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Entrance(
                index: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      LucideIcons.badgeCheck,
                      color: AppColors.success,
                      size: 17,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Đã xác thực',
                      style: TextStyle(color: AppColors.success),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Entrance(
                index: 2,
                child: Text('Chào mừng, $name!', style: AppTextStyles.heading),
              ),
              const SizedBox(height: 6),
              Entrance(index: 2, child: Text(email, style: AppTextStyles.body)),
              const SizedBox(height: 16),
              TweenAnimationBuilder<double>(
                duration: const Duration(seconds: 1),
                tween: Tween<double>(begin: 0, end: 1),
                builder: (_, double value, _) => SizedBox(
                  width: 120,
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.accent,
                    backgroundColor: AppColors.stone,
                    value: value,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
