import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/motion_icon_button.dart';

class ConversationComposer extends StatefulWidget {
  const ConversationComposer({
    super.key,
    required this.initialText,
    required this.onChanged,
    required this.onSend,
    required this.onAttach,
  });
  final String initialText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSend;
  final VoidCallback onAttach;

  @override
  State<ConversationComposer> createState() => _ConversationComposerState();
}

class _ConversationComposerState extends State<ConversationComposer> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initialText,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _changed(String value) {
    widget.onChanged(value);
    setState(() {});
  }

  void _send() {
    final String value = _text.text;
    if (value.trim().isEmpty) return;
    _text.clear();
    _changed('');
    widget.onSend(value);
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            MotionIconButton(
              label: 'Đính kèm',
              icon: LucideIcons.plus,
              background: AppColors.stone,
              onPressed: widget.onAttach,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _text,
                onChanged: _changed,
                minLines: 1,
                maxLines: 5,
                maxLength: 2000,
                textInputAction: TextInputAction.newline,
                style: AppTextStyles.body.copyWith(color: AppColors.ink),
                buildCounter:
                    (
                      context, {
                      required currentLength,
                      required isFocused,
                      required maxLength,
                    }) => currentLength > 1800
                    ? Text('$currentLength/2000', style: AppTextStyles.caption)
                    : null,
                decoration: InputDecoration(
                  hintText: 'Nhập tin nhắn…',
                  hintMaxLines: 1,
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  enabledBorder: _border(AppColors.line),
                  focusedBorder: _border(AppColors.ink),
                ),
              ),
            ),
            const SizedBox(width: 8),
            MotionIconButton(
              label: 'Gửi tin nhắn',
              icon: LucideIcons.arrowUp,
              filled: true,
              onPressed: _text.text.trim().isEmpty ? null : _send,
            ),
          ],
        ),
      ),
    ),
  );

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(22),
    borderSide: BorderSide(color: color),
  );
}
