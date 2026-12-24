import 'dart:math';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../controllers/reschedule_controller.dart';
import '../models/my_appointment.dart';
import '../services/appointment_service.dart';
import '../utils/appointment_time.dart';
import 'widgets/booking_day_picker.dart';
import 'widgets/booking_slot_grid.dart';

/// What the detail screen has to do after the sheet closes.
class RescheduleResult {
  const RescheduleResult({this.moved, this.reload = false});

  final MyAppointment? moved;
  final bool reload;
}

Future<RescheduleResult> showRescheduleSheet(
  BuildContext context,
  MyAppointment appointment, {
  required AppointmentService service,
  DateTime Function()? clock,
}) async {
  final RescheduleController controller = RescheduleController(
    service,
    appointment,
    clock: clock,
  );
  final MyAppointment? moved = await showModalBottomSheet<MyAppointment>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: AppColors.surface,
    builder: (_) => RescheduleSheet(controller: controller),
  );
  return RescheduleResult(
    moved: moved,
    reload: moved == null && (controller.uncertain || controller.outdated),
  );
}

/// Owns [controller] and disposes it with the sheet.
class RescheduleSheet extends StatefulWidget {
  const RescheduleSheet({super.key, required this.controller});

  final RescheduleController controller;

  @override
  State<RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends State<RescheduleSheet> {
  late final ScrollController _days;

  RescheduleController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    final int index = _controller.days.indexOf(_controller.selectedDay);
    _days = ScrollController(
      initialScrollOffset: max(0, index - 2) * BookingDayPicker.extent,
    );
    _controller.load();
  }

  @override
  void dispose() {
    _days.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final MyAppointment? moved = await _controller.confirm();
    if (moved != null && mounted) Navigator.of(context).pop(moved);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, Widget? child) => PopScope(
        canPop: !_controller.sending,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .9,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                    child: _body(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: _footer(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    final DateTime start = vietnamTime(_controller.appointment.startsAt);
    final String? advisor = _controller.appointment.advisorName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text('Đổi lịch hẹn', style: AppTextStyles.heading),
            ),
            IconButton(
              onPressed: _controller.sending
                  ? null
                  : () => Navigator.of(context).pop(),
              icon: const Icon(LucideIcons.x, size: 20),
              tooltip: 'Đóng đổi lịch',
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Lịch hiện tại: ${appointmentTime(start)} · '
          '${appointmentWeekday(start)}, ${appointmentDate(start)}',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 4),
        Text(
          advisor == null
              ? 'Lịch mới sẽ cần được xác nhận lại.'
              : 'Vẫn là chuyên viên $advisor. Lịch mới sẽ cần được xác nhận lại.',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 20),
        Text('CHỌN NGÀY', style: AppTextStyles.mono()),
        const SizedBox(height: 10),
        BookingDayPicker(
          days: _controller.days,
          selected: _controller.selectedDay,
          onSelected: _controller.selectDay,
          controller: _days,
        ),
        const SizedBox(height: 20),
        Text('CHỌN GIỜ', style: AppTextStyles.mono()),
        const SizedBox(height: 10),
        if (_controller.loading)
          _loading()
        else if (!_controller.loadFailed) ...<Widget>[
          BookingSlotGrid(
            slots: _controller.slots,
            selected: _controller.selectedSlot,
            onSelected: _controller.selectSlot,
          ),
          if (!_controller.hasFreeSlot)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Chuyên viên không còn giờ trống trong ngày này, '
                'vui lòng chọn ngày khác.',
                style: TextStyle(color: AppColors.accent),
              ),
            ),
        ],
        if (_controller.message case final String message) ...<Widget>[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                message,
                style: const TextStyle(color: AppColors.accent),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _loading() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 24),
    child: Center(child: CircularProgressIndicator()),
  );

  Widget _footer() {
    if (_controller.outdated) {
      return SecondaryButton(
        label: 'Xem lại lịch hẹn',
        onPressed: () => Navigator.of(context).pop(),
      );
    }
    if (_controller.loadFailed) {
      return SecondaryButton(label: 'Thử lại', onPressed: _controller.load);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (_controller.waking)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Máy chủ đang khởi động…',
              style: AppTextStyles.caption,
            ),
          ),
        PrimaryButton(
          label: 'Xác nhận đổi lịch',
          loading: _controller.sending,
          onPressed: _controller.selectedSlot == null ? null : _confirm,
        ),
      ],
    );
  }
}
