import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

class OtpCodeInput extends StatefulWidget {
  const OtpCodeInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.shakeNonce = 0,
    this.autofocus = true,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final int shakeNonce;
  final bool autofocus;

  @override
  State<OtpCodeInput> createState() => _OtpCodeInputState();
}

class _OtpCodeInputState extends State<OtpCodeInput>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  late final FocusNode _focusNode = FocusNode()..addListener(_focusChanged);
  late final AnimationController _shakeController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  @override
  void didUpdateWidget(covariant OtpCodeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeNonce != oldWidget.shakeNonce && widget.shakeNonce != 0) {
      _shakeController.forward(from: 0);
    }
    if (_controller.text != widget.value) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_focusChanged)
      ..dispose();
    _shakeController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      textField: true,
      label: 'Mã xác minh 6 số',
      onTap: _focusNode.requestFocus,
      child: AnimatedBuilder(
        animation: _shakeController,
        child: SizedBox(
          height: 68,
          child: Stack(
            children: <Widget>[
              Positioned.fill(child: _boxes(context)),
              Positioned.fill(
                child: ExcludeSemantics(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    autofocus: widget.autofocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: const <String>[AutofillHints.oneTimeCode],
                    maxLength: 6,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: widget.onChanged,
                    style: AppTextStyles.body.copyWith(
                      color: const Color(0x00000000),
                    ),
                    cursorColor: const Color(0x00000000),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        builder: (BuildContext context, Widget? child) {
          final double offset = AppMotion.reduced(context)
              ? 0
              : math.sin(_shakeController.value * math.pi * 5) *
                    (1 - _shakeController.value) *
                    7;
          return Transform.translate(offset: Offset(offset, 0), child: child);
        },
      ),
    );
  }

  Widget _boxes(BuildContext context) {
    return Row(
      children: List<Widget>.generate(6, (int index) {
        final bool filled = index < widget.value.length;
        final bool active = index == widget.value.length;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: index == 5 ? 0 : AppSpacing.gap / 3,
            ),
            child: AnimatedContainer(
              duration: AppMotion.duration(context, AppMotion.fast),
              height: 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: filled ? AppColors.accentSoft : AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                border: Border.all(
                  color: active && _focusNode.hasFocus
                      ? AppColors.accent
                      : AppColors.line,
                  width: active && _focusNode.hasFocus ? 2 : 1,
                ),
              ),
              child: AnimatedSwitcher(
                duration: AppMotion.duration(context, AppMotion.fast),
                transitionBuilder: (
                  Widget child,
                  Animation<double> animation,
                ) => ScaleTransition(scale: animation, child: child),
                child: filled
                    ? Text(
                        widget.value[index],
                        key: ValueKey<String>(widget.value[index]),
                        style: AppTextStyles.heading.copyWith(
                          color: AppColors.ink,
                          fontSize: 22,
                        ),
                      )
                    : active && _focusNode.hasFocus
                    ? Container(
                        key: const ValueKey<String>('caret'),
                        width: 2,
                        height: 24,
                        color: AppColors.accent,
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        );
      }),
    );
  }
}
