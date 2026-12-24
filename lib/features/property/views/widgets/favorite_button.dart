import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../controllers/favorites_controller.dart';

class FavoriteButton extends StatefulWidget {
  const FavoriteButton({super.key, required this.propertyId, this.size = 44});

  final String propertyId;
  final double size;

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    value: 1,
  );

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FavoritesController favorites = context.watch<FavoritesController>();
    final bool saved = favorites.isSaved(widget.propertyId);
    return Semantics(
      button: true,
      label: saved ? 'Bỏ lưu bất động sản' : 'Lưu bất động sản',
      child: SizedBox.square(
        dimension: widget.size,
        child: IconButton(
          onPressed: favorites.isBusy(widget.propertyId)
              ? null
              : () => _toggle(context, favorites, saved),
          style: IconButton.styleFrom(
            backgroundColor: saved
                ? AppColors.accent
                : AppColors.surface.withValues(alpha: .94),
            foregroundColor: saved ? AppColors.onDark : AppColors.ink,
          ),
          icon: ScaleTransition(
            scale: Tween<double>(
              begin: .86,
              end: 1,
            ).animate(CurvedAnimation(parent: _pop, curve: AppMotion.pop)),
            child: Icon(LucideIcons.bookmark, size: widget.size < 44 ? 18 : 20),
          ),
        ),
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    FavoritesController favorites,
    bool wasSaved,
  ) async {
    HapticFeedback.lightImpact();
    if (!AppMotion.reduced(context)) {
      _pop
        ..reset()
        ..forward();
    }
    final String? error = await favorites.toggle(widget.propertyId);
    if (!context.mounted) {
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    final String message = error ?? (wasSaved ? 'Đã bỏ lưu' : 'Đã lưu');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text(message),
          action: error != null || wasSaved || router == null
              ? null
              : SnackBarAction(
                  label: 'Xem đã lưu',
                  textColor: AppColors.onDark,
                  onPressed: () => router.push(AppRoutePaths.saved),
                ),
        ),
      );
  }
}
