import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../controllers/chat_controller.dart';
import 'chat_photo_tray.dart';
import 'photo_picker_sheet.dart';

part 'chat_composer_send_button.dart';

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
  int _focusRequest = 0;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController();
    _focus = FocusNode()..addListener(_focusChanged);
    _pop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    final String? restored = widget.controller.takeRestoredText();
    if (restored != null) {
      _text.text = restored;
      _lastText = restored;
    }
    widget.controller.addListener(_controllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_controllerChanged);
    _focus
      ..removeListener(_focusChanged)
      ..dispose();
    _text.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _controllerChanged() {
    final String? restored = widget.controller.takeRestoredText();
    if (restored != null && restored != _text.text) {
      _text.value = TextEditingValue(
        text: restored,
        selection: TextSelection.collapsed(offset: restored.length),
      );
      _lastText = restored;
    }
    if (widget.controller.composerFocusRequest != _focusRequest) {
      _focusRequest = widget.controller.composerFocusRequest;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
    if (mounted) setState(() {});
  }

  void _textChanged(String value) {
    if (_lastText.isEmpty && value.isNotEmpty && !AppMotion.reduced(context)) {
      _pop.forward(from: 0);
    }
    _lastText = value;
    if (mounted) setState(() {});
  }

  void _focusChanged() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  void _send() {
    final ChatController controller = widget.controller;
    if (controller.busy || controller.preparingPhotos) return;
    final String value = _text.text;
    final bool withPhotos = controller.photos.isNotEmpty;
    final int limit = withPhotos ? 1000 : 2000;
    if (value.length > limit || controller.badPhoto != null) return;
    if (value.trim().isEmpty && !withPhotos) return;
    if (withPhotos) {
      controller.sendPhotos(value);
    } else {
      controller.send(value);
    }
    _text.clear();
    _lastText = '';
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
    final TextRange composing = _text.value.composing;
    if (composing.isValid && !composing.isCollapsed) return;
    // Let the IME finish its frame before reading the composing range again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final TextRange current = _text.value.composing;
      if (current.isValid && !current.isCollapsed) return;
      _send();
    });
  }

  Future<void> _openPhotoSheet() async {
    await chooseAssistantPhotoSource(
      context,
      hasCamera: widget.controller.hasCamera,
      onSelected: (PhotoSourceChoice choice) =>
          choice == PhotoSourceChoice.camera
          ? widget.controller.addFromCamera()
          : widget.controller.addFromGallery(),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (BuildContext context, Widget? child) {
      final ChatController controller = widget.controller;
      final bool busy = controller.busy;
      final bool hasPhotos = controller.photos.isNotEmpty;
      final int limit = hasPhotos ? 1000 : 2000;
      final int count = _text.text.length;
      final bool overLimit = count > limit;
      final bool atLimit = count >= limit;
      final bool canSend =
          (hasPhotos || _text.text.trim().isNotEmpty) &&
          !busy &&
          !controller.preparingPhotos &&
          controller.badPhoto == null &&
          !overLimit;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (controller.photoNotice != null)
              ChatPhotoNotice(
                text: controller.photoNotice!,
                onDismiss: controller.clearPhotoNotice,
              ),
            if (hasPhotos || controller.preparingPhotos)
              ChatPhotoTray(controller: controller),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                MotionIconButton(
                  icon: LucideIcons.imagePlus,
                  label: 'Gửi ảnh bất động sản',
                  color: controller.canAddPhoto
                      ? AppColors.ink
                      : AppColors.muted,
                  background: AppColors.surface,
                  onPressed: controller.canAddPhoto ? _openPhotoSheet : null,
                ),
                const SizedBox(width: 6),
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
                        color: atLimit || _focused
                            ? AppColors.accent
                            : AppColors.line,
                        width: atLimit || _focused ? 1.5 : 1,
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
                _sendButton(busy, canSend),
              ],
            ),
            if (count >= limit - 200)
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '$count/$limit',
                  style: AppTextStyles.caption.copyWith(
                    color: overLimit ? AppColors.accent : null,
                  ),
                ),
              ),
            if (atLimit)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  hasPhotos
                      ? 'Tin nhắn kèm ảnh tối đa 1.000 ký tự.'
                      : 'Tin nhắn tối đa 2.000 ký tự.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.accent,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            const Text(
              'AI có thể sai sót, hãy kiểm tra thông tin quan trọng.',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      );
    },
  );
}
