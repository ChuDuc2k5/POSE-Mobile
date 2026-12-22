import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.icon,
    this.hint,
    this.obscure = false,
    this.toggle,
    this.keyboardType,
    this.onSubmitted,
    this.error,
    this.autofillHints,
    this.enabled = true,
    this.trailingLabel,
    this.onTrailing,
  });

  final String label;
  final TextEditingController controller;
  final IconData? icon;
  final String? hint;
  final bool obscure;
  final VoidCallback? toggle;
  final TextInputType? keyboardType;
  final VoidCallback? onSubmitted;
  final String? error;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final String? trailingLabel;
  final VoidCallback? onTrailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (trailingLabel == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text(label, style: AppTextStyles.label),
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Text(label, style: AppTextStyles.label),
                ),
              ),
              Flexible(
                child: TextButton(
                  onPressed: enabled ? onTrailing : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.only(left: 12, bottom: 7),
                    alignment: Alignment.bottomRight,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    trailingLabel!,
                    textAlign: TextAlign.end,
                    style: AppTextStyles.link.copyWith(fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        TextField(
          controller: controller,
          enabled: enabled,
          obscureText: obscure,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 15),
          textInputAction: onSubmitted == null
              ? TextInputAction.next
              : TextInputAction.done,
          onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          autofillHints:
              autofillHints ??
              (keyboardType == TextInputType.emailAddress
                  ? const <String>[AutofillHints.email]
                  : null),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon == null
                ? null
                : Icon(icon, size: 19, color: AppColors.muted),
            suffixIcon: toggle == null
                ? null
                : IconButton(
                    onPressed: toggle,
                    tooltip: obscure ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                    icon: Icon(
                      obscure ? LucideIcons.eyeOff : LucideIcons.eye,
                      color: AppColors.muted,
                    ),
                  ),
            errorText: error,
          ),
        ),
      ],
    );
  }
}
