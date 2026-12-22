import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTextStyles {
  static const title = TextStyle(
    fontSize: 28,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const heading = TextStyle(
    fontSize: 26,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontSize: 15,
    height: 1.45,
    color: AppColors.muted,
  );
  static const label = TextStyle(
    fontSize: 13,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 1.35,
    color: AppColors.muted,
  );

  static TextStyle mono({Color? color, double? fontSize}) {
    return GoogleFonts.jetBrainsMono(
      color: color ?? AppColors.muted,
      fontSize: fontSize ?? 10,
      fontWeight: FontWeight.w600,
      letterSpacing: .8,
    );
  }

  static const link = TextStyle(
    color: AppColors.accent,
    fontWeight: FontWeight.w700,
  );

  static const heroWordmark = TextStyle(
    color: AppColors.onDark,
    letterSpacing: 4,
    fontSize: 26,
    fontWeight: FontWeight.w800,
  );

  static const heroTagline = TextStyle(
    color: AppColors.onDarkMuted,
    letterSpacing: 1.5,
    fontSize: 9,
    fontWeight: FontWeight.w600,
  );
}
