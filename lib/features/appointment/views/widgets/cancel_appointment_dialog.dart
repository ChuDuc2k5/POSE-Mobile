import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../controllers/appointment_detail_controller.dart';
import '../../models/my_appointment.dart';

class CancelAppointmentDialog extends StatefulWidget {
  const CancelAppointmentDialog({super.key, required this.controller});
  final AppointmentDetailController controller;

  @override
  State<CancelAppointmentDialog> createState() =>
      _CancelAppointmentDialogState();
}

class _CancelAppointmentDialogState extends State<CancelAppointmentDialog> {
  static const List<String> _reasons = <String>[
    'Tôi bận vào thời gian này',
    'Đã tìm được căn khác',
    'Muốn đổi sang căn khác',
    'Lý do khác',
  ];
  final TextEditingController _other = TextEditingController();
  int _choice = 0;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sending,
    child: Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.accentSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.calendarX,
                size: 21,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 16),
            const Text('Huỷ lịch xem nhà?', style: AppTextStyles.label),
            const SizedBox(height: 8),
            const Text(
              'Chuyên viên sẽ được thông báo. Vui lòng cho biết lý do để TERAVA hỗ trợ tốt hơn.',
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 16),
            ...List<Widget>.generate(_reasons.length, _reason),
            const SizedBox(height: 12),
            TextField(
              controller: _other,
              enabled: _choice == 3 && !_sending,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Lý do khác (tuỳ chọn)',
                filled: true,
                fillColor: AppColors.stone,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: AppTextStyles.body.copyWith(color: AppColors.accent),
              ),
            ],
            if (widget.controller.cancellationUncertain)
              TextButton(
                onPressed: _sending ? null : () => _reload(),
                child: const Text('Thử lại'),
              ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                const Icon(LucideIcons.info, size: 14, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Chuyên viên sẽ được thông báo ngay.',
                    style: AppTextStyles.caption,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Huỷ lịch',
              loading: _sending,
              onPressed: !_sending && widget.controller.canCancel
                  ? _submit
                  : null,
            ),
            const SizedBox(height: 8),
            SecondaryButton(
              label: 'Giữ lịch',
              onPressed: _sending ? null : () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _reason(int index) => Semantics(
    checked: index == _choice,
    inMutuallyExclusiveGroup: true,
    label: _reasons[index],
    onTap: _sending ? null : () => setState(() => _choice = index),
    child: ExcludeSemantics(
      child: SizedBox(
        width: double.infinity,
        child: Pressable(
          enabled: !_sending,
          child: TextButton(
            onPressed: _sending ? null : () => setState(() => _choice = index),
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              foregroundColor: AppColors.ink,
              minimumSize: const Size.fromHeight(48),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            ),
            child: Row(
              children: <Widget>[
                AnimatedSwitcher(
                  duration: AppMotion.duration(context, AppMotion.fast),
                  child: Icon(
                    index == _choice
                        ? LucideIcons.circleDot
                        : LucideIcons.circle,
                    key: ValueKey<bool>(index == _choice),
                    size: 20,
                    color: index == _choice ? AppColors.ink : AppColors.line,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_reasons[index], style: AppTextStyles.body),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _reload() async {
    final String? id = widget.controller.appointment?.id;
    if (id == null) return;
    setState(() => _sending = true);
    await widget.controller.load(id);
    if (!mounted) return;
    if (widget.controller.appointment?.status == AppointmentStatus.cancelled) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _sending = false;
      _error = widget.controller.error;
    });
  }

  Future<void> _submit() async {
    if (_sending || !widget.controller.canCancel) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final String typed = _other.text.trim();
    final String reason = _choice == 3
        ? (typed.isEmpty ? _reasons[3] : typed)
        : _reasons[_choice];
    final ApiException? failure = await widget.controller.cancel(reason);
    if (!mounted) return;
    if (failure == null) {
      Navigator.pop(context, true);
      return;
    }
    if (failure.status == 409 ||
        failure.code == 'NOT_CANCELLABLE' ||
        failure.status == 404 ||
        failure.code == 'NOT_FOUND') {
      final String? id = widget.controller.appointment?.id;
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, false);
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
      if (id != null) await widget.controller.load(id);
      return;
    }
    setState(() {
      _sending = false;
      _error = failure.message;
    });
  }
}
