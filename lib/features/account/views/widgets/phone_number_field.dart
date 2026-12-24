import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../controllers/phone_verify_controller.dart';

class PhoneNumberField extends StatefulWidget {
  const PhoneNumberField({
    super.key,
    required this.value,
    required this.onChanged,
    this.error,
    this.enabled = true,
    this.autofocus = false,
    this.onFocusLost,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? error;
  final bool enabled;
  final bool autofocus;
  final VoidCallback? onFocusLost;

  @override
  State<PhoneNumberField> createState() => _PhoneNumberFieldState();
}

class _PhoneNumberFieldState extends State<PhoneNumberField> {
  late final TextEditingController _controller = TextEditingController(
    text: PhoneVerifyController.formatNational(widget.value),
  );
  late final FocusNode _focusNode = FocusNode()..addListener(_focusChanged);

  @override
  void didUpdateWidget(covariant PhoneNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final String next = PhoneVerifyController.formatNational(widget.value);
    if (next != _controller.text) {
      _controller.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_focusChanged)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (!_focusNode.hasFocus) widget.onFocusLost?.call();
    if (mounted) setState(() {});
  }

  void _changed(String value) {
    final String formatted = PhoneVerifyController.formatNational(value);
    if (formatted != value) {
      _controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    widget.onChanged(formatted);
  }

  @override
  Widget build(BuildContext context) {
    final Color border = widget.error != null
        ? AppColors.accent
        : _focusNode.hasFocus
        ? AppColors.ink
        : AppColors.line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('Số điện thoại', style: AppTextStyles.label),
        const SizedBox(height: 7),
        AnimatedContainer(
          duration: AppMotion.duration(context, AppMotion.fast),
          constraints: const BoxConstraints(minHeight: AppSpacing.control),
          decoration: BoxDecoration(
            color: widget.enabled ? AppColors.surface : AppColors.stone,
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            border: Border.all(
              color: border,
              width: _focusNode.hasFocus ? 2 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              const SizedBox(width: 14),
              const _VietnamFlag(),
              const SizedBox(width: 8),
              const Text('+84', style: AppTextStyles.label),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  autofocus: widget.autofocus,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  onChanged: _changed,
                  style: AppTextStyles.body.copyWith(color: AppColors.ink),
                  decoration: const InputDecoration(
                    hintText: '909 123 456',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ),
        if (widget.error != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            widget.error!,
            style: AppTextStyles.caption.copyWith(color: AppColors.accent),
          ),
        ],
      ],
    );
  }
}

class _VietnamFlag extends StatelessWidget {
  const _VietnamFlag();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(24, 16),
      painter: _VietnamFlagPainter(),
    );
  }
}

class _VietnamFlagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = AppColors.accent;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(2)),
      paint,
    );
    final Path star = Path();
    final Offset center = Offset(size.width / 2, size.height / 2);
    for (int index = 0; index < 10; index++) {
      final double angle = -3.14159265359 / 2 + index * 3.14159265359 / 5;
      final double radius = index.isEven ? 4.3 : 1.8;
      final Offset point = center + Offset.fromDirection(angle, radius);
      if (index == 0) {
        star.moveTo(point.dx, point.dy);
      } else {
        star.lineTo(point.dx, point.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFD447));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
