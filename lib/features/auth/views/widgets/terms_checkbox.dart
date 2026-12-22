import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'field_error.dart';

class TermsCheckbox extends StatefulWidget {
  const TermsCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.error,
    this.compact = false,
    this.social = false,
    this.onTerms,
    this.onPrivacy,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? error;
  final bool compact;
  final bool social;
  final VoidCallback? onTerms;
  final VoidCallback? onPrivacy;

  @override
  State<TermsCheckbox> createState() => _TermsCheckboxState();
}

class _TermsCheckboxState extends State<TermsCheckbox>
    with SingleTickerProviderStateMixin {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;
  late final AnimationController _popController = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
  );

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()..onTap = widget.onTerms;
    _privacyRecognizer = TapGestureRecognizer()..onTap = widget.onPrivacy;
  }

  @override
  void didUpdateWidget(covariant TermsCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    _termsRecognizer.onTap = widget.onTerms;
    _privacyRecognizer.onTap = widget.onPrivacy;
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    _popController.dispose();
    super.dispose();
  }

  void _toggle() {
    HapticFeedback.selectionClick();
    if (AppMotion.reduced(context)) {
      _popController.value = 1;
    } else {
      _popController
        ..reset()
        ..forward();
    }
    widget.onChanged(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final List<InlineSpan> terms = widget.social
        ? <InlineSpan>[
            const TextSpan(text: 'Tôi đồng ý với '),
            TextSpan(
              text: 'điều khoản',
              style: AppTextStyles.link,
              recognizer: _termsRecognizer,
            ),
            const TextSpan(text: ' và '),
            TextSpan(
              text: 'chính sách quyền riêng tư',
              style: AppTextStyles.link,
              recognizer: _privacyRecognizer,
            ),
            const TextSpan(text: ' khi tiếp tục với Google hoặc Facebook.'),
          ]
        : <InlineSpan>[
            const TextSpan(text: 'Tôi đồng ý với '),
            TextSpan(
              text: 'điều khoản sử dụng',
              style: AppTextStyles.link,
              recognizer: _termsRecognizer,
            ),
            const TextSpan(text: ' và '),
            TextSpan(
              text: 'thông tin quyền riêng tư',
              style: AppTextStyles.link,
              recognizer: _privacyRecognizer,
            ),
            const TextSpan(text: '.'),
          ];
    final Widget checkbox = Semantics(
      checked: widget.value,
      label: 'Đồng ý với điều khoản',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggle,
        child: SizedBox.square(
          dimension: 48,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                border: widget.error == null
                    ? null
                    : Border.all(color: AppColors.accent),
                borderRadius: BorderRadius.circular(4),
              ),
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: Checkbox(
                    value: widget.value,
                    onChanged: (_) {},
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final Widget content = Stack(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 30, top: 16),
          child: Text.rich(
            TextSpan(style: AppTextStyles.caption, children: terms),
          ),
        ),
        checkbox,
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        content,
        if (widget.error != null) FieldError(widget.error!),
      ],
    );
  }
}
