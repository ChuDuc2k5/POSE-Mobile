import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/primary_button.dart';
import '../models/report_reason.dart';
import '../services/property_service.dart';

/// True once the report has been sent.
Future<bool> showReportSheet(
  BuildContext context,
  String propertyId,
  PropertyService service,
) async =>
    await showAppSheet<bool>(
      context,
      useRootNavigator: true,
      builder: (_) => ReportSheet(propertyId: propertyId, service: service),
    ) ??
    false;

class ReportSheet extends StatefulWidget {
  const ReportSheet({
    super.key,
    required this.propertyId,
    required this.service,
  });

  final String propertyId;
  final PropertyService service;

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  final TextEditingController _note = TextEditingController();
  ReportReason? _reason;
  bool _sending = false;
  String? _error;

  /// "Other" says nothing on its own, so it needs a few words.
  bool get _ready =>
      !_sending &&
      _reason != null &&
      (_reason != ReportReason.other || _note.text.trim().length >= 5);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sending,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text('Báo tin không đúng', style: AppTextStyles.heading),
        const SizedBox(height: 6),
        const Text(
          'TERAVA sẽ kiểm tra lại tin này. Bạn thấy điều gì chưa đúng?',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final ReportReason reason in ReportReason.values)
              ChoiceChip(
                label: Text(reason.label),
                selected: _reason == reason,
                showCheckmark: false,
                onSelected: _sending
                    ? null
                    : (_) => setState(() => _reason = reason),
                selectedColor: AppColors.ink,
                side: const BorderSide(color: AppColors.line),
                labelStyle: TextStyle(
                  color: _reason == reason ? AppColors.onDark : AppColors.ink,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _note,
          enabled: !_sending,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: _reason == ReportReason.other
                ? 'Mô tả vấn đề (ít nhất 5 ký tự)'
                : 'Mô tả thêm (tuỳ chọn)',
            alignLabelWithHint: true,
            filled: true,
            fillColor: AppColors.bg,
            border: const OutlineInputBorder(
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
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Gửi báo tin',
          loading: _sending,
          onPressed: _ready ? _send : null,
        ),
        const SizedBox(height: 16),
      ],
    ),
  );

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    String message = 'Chưa gửi được báo tin. Vui lòng thử lại.';
    try {
      await widget.service.report(
        widget.propertyId,
        _reason!,
        _note.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
      return;
    } on ApiException catch (failure) {
      message = failure.message;
    } catch (_) {
      // Keep the general message.
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = message;
    });
  }
}
