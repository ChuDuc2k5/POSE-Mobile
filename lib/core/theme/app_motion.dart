import 'package:material_ui/material_ui.dart';

class AppMotion {
  static const Duration press = Duration(milliseconds: 110);
  static const Duration release = Duration(milliseconds: 200);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 260);
  static const Duration entrance = Duration(milliseconds: 420);
  static const Duration stagger = Duration(milliseconds: 70);
  static const Duration message = Duration(milliseconds: 320);
  static const Duration photoZoom = Duration(seconds: 6);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve pop = Curves.easeOutBack;

  static bool reduced(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context);
  }

  static Duration duration(BuildContext context, Duration value) {
    return reduced(context) ? Duration.zero : value;
  }
}
