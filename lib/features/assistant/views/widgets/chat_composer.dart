import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../controllers/chat_controller.dart';

class ChatComposer extends StatefulWidget {
  const ChatComposer({super.key, required this.controller});

  final ChatController controller;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _text;
  late final FocusNode _focus;
  late final AnimationController _pop;
  bool _focused = false;
  String _lastText = '';

  @override
  void initState() {
    super.initState();
    _text = TextEditingController();
    _focus = FocusNode()..addListener(_focusChanged);
    _pop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_focusChanged)
      ..dispose();
    _text.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _textChanged(String value) {
    if (_lastText.isEmpty && value.isNotEmpty && !AppMotion.reduced(context)) {
      _pop.forward(from: 0);
    }
    _lastText = value;
    if (mounted) {
      setState(() {});
    }
  }

  void _focusChanged() {
    if (mounted) {
      setState(() => _focused = _focus.hasFocus);
    }
  }

  void _send() {
    if (widget.controller.busy) return;
    final String value = _text.text;
    if (value.trim().isEmpty) return;
    _text.clear();
    _lastText = '';
    widget.controller.send(value);
    setState(() {});
  }

  KeyEventResult _keyEvent(FocusNode node, KeyEvent event) {
    final bool enter =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    final bool composing =
        _text.value.composing.isValid && !_text.value.composing.isCollapsed;
    if (event is KeyDownEvent && enter && !composing) {
      if (HardwareKeyboard.instance.isShiftPressed) {
        return KeyEventResult.ignored;
      }
      _send();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _submit() {
    final bool composing =
        _text.value.composing.isValid && !_text.value.composing.isCollapsed;
    if (!composing) _send();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (BuildContext context, Widget? child) {
        final bool busy = widget.controller.busy;
        final int count = _text.text.length;
        final bool full = count >= 2000;
        final bool canSend = _text.text.trim().isNotEmpty && !busy;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: AnimatedContainer(
                      duration: AppMotion.duration(context, AppMotion.fast),
                      constraints: const BoxConstraints(
                        minHeight: 52,
                        maxHeight: 150,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: full || _focused
                              ? AppColors.accent
                              : AppColors.line,
                          width: full || _focused ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Expanded(
                            child: Focus(
                              onKeyEvent: _keyEvent,
                              child: TextField(
                                controller: _text,
                                focusNode: _focus,
                                maxLines: 5,
                                minLines: 1,
                                maxLength: 2000,
                                textInputAction: TextInputAction.newline,
                                onChanged: _textChanged,
                                onSubmitted: (_) => _submit(),
                                onTapOutside: (_) => _focus.unfocus(),
                                decoration: const InputDecoration(
                                  hintText: 'Hỏi về căn hộ, giá, khu vực…',
                                  hintMaxLines: 1,
                                  // The rounded frame around the field is the only border.
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  counterText: '',
                                  contentPadding: EdgeInsets.fromLTRB(
                                    18,
                                    14,
                                    4,
                                    14,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          MotionIconButton(
                            icon: LucideIcons.mic,
                            label: 'Mở nhập bằng giọng nói',
                            size: 44,
                            background: AppColors.stone,
                            onPressed: busy
                                ? null
                                : () => context.push('/assistant/voice'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedBuilder(
                    animation: _pop,
                    builder: (BuildContext context, Widget? child) {
                      final double scale = _pop.value < .5
                          ? 1 + _pop.value * .16
                          : 1.08 - (_pop.value - .5) * .16;
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: AnimatedSwitcher(
                      duration: AppMotion.duration(context, AppMotion.fast),
                      child: MotionIconButton(
                        key: ValueKey<bool>(busy),
                        icon: busy ? LucideIcons.square : LucideIcons.send,
                        label: busy ? 'Dừng trả lời' : 'Gửi tin nhắn',
                        filled: true,
                        background: busy ? AppColors.ink : AppColors.accent,
                        onPressed: busy
                            ? widget.controller.stop
                            : (canSend ? _send : null),
                      ),
                    ),
                  ),
                ],
              ),
              if (count >= 1800)
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$count/2000',
                    style: AppTextStyles.caption.copyWith(
                      color: full ? AppColors.accent : null,
                    ),
                  ),
                ),
              if (full)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Tin nhắn tối đa 2.000 ký tự.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.accent,
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                'AI có thể sai sót, hãy kiểm tra thông tin quan trọng.',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        );
      },
    );
  }
}
