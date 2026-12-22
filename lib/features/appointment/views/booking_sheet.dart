import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../property/models/property.dart';
import '../../property/services/property_service.dart';
import '../controllers/appointment_controller.dart';
import '../services/appointment_service.dart';
import 'widgets/booking_day_picker.dart';
import 'widgets/booking_fields.dart';
import 'widgets/booking_sales_picker.dart';
import 'widgets/booking_slot_grid.dart';
import 'widgets/booking_success.dart';
import 'widgets/booking_summary.dart';

Future<void> showBookingSheet(
  BuildContext context,
  Property property, {
  AppointmentService? service,
  DateTime Function()? clock,
  String Function()? requestKeyFactory,
}) async {
  final AppointmentService appointmentService =
      service ?? Provider.of<AppointmentService>(context, listen: false);
  PropertyService? propertyService;
  try {
    propertyService = Provider.of<PropertyService>(context, listen: false);
  } on ProviderNotFoundException {
    propertyService = null;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: AppColors.surface,
    builder: (BuildContext sheetContext) {
      return BookingSheet(
        property: property,
        service: appointmentService,
        propertyService: propertyService,
        clock: clock,
        requestKeyFactory: requestKeyFactory,
      );
    },
  );
}

class BookingSheet extends StatefulWidget {
  const BookingSheet({
    super.key,
    required this.property,
    required this.service,
    this.propertyService,
    this.controller,
    this.clock,
    this.requestKeyFactory,
  });

  final Property property;
  final AppointmentService service;
  final PropertyService? propertyService;
  final AppointmentController? controller;
  final DateTime Function()? clock;
  final String Function()? requestKeyFactory;

  @override
  State<BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<BookingSheet> {
  late final AppointmentController _controller;
  late final bool _ownsController;
  late final TextEditingController _phoneController;
  late final TextEditingController _noteController;
  String? _phoneError;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        AppointmentController(
          widget.service,
          propertyId: widget.property.id,
          clock: widget.clock,
          requestKeyFactory: widget.requestKeyFactory,
        );
    _phoneController = TextEditingController();
    _noteController = TextEditingController();
    _controller.addListener(_refresh);
    if (_controller.status == AppointmentStatus.idle) {
      _controller.load(widget.property.id);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    if (_ownsController) {
      _controller.dispose();
    }
    _phoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_controller.isSending,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return SafeArea(
            top: false,
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 180),
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .9,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                        child: _controller.isSuccess
                            ? BookingSuccess(
                                day: _controller.bookedDay!,
                                slot: _controller.bookedSlot!,
                                salesName: _controller.bookedSalesName,
                                onDone: () => Navigator.of(context).pop(),
                              )
                            : _form(context),
                      ),
                    ),
                    if (!_controller.isSuccess) _footer(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _form(BuildContext context) {
    final String? coverUrl = widget.property.coverId == null
        ? null
        : widget.propertyService?.imageUrl(widget.property.coverId!);
    final bool hasSlots =
        _controller.status != AppointmentStatus.error ||
        _controller.slots.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _heading(context),
        const SizedBox(height: 14),
        BookingSummary(property: widget.property, coverUrl: coverUrl),
        const SizedBox(height: 22),
        Text('CHỌN NGÀY', style: AppTextStyles.mono()),
        const SizedBox(height: 10),
        BookingDayPicker(
          days: _controller.days,
          selected: _controller.selectedDay,
          onSelected: _controller.selectDay,
        ),
        const SizedBox(height: 20),
        Text('CHỌN GIỜ', style: AppTextStyles.mono()),
        const SizedBox(height: 10),
        if (_controller.isLoading && _controller.slots.isEmpty)
          _loading('Đang tải khung giờ…')
        else if (!hasSlots)
          _errorState()
        else ...<Widget>[
          BookingSlotGrid(
            slots: _controller.slots,
            selected: _controller.selectedSlot,
            onSelected: _controller.selectSlot,
          ),
          if (!_controller.hasFreeSlot &&
              _controller.status == AppointmentStatus.loaded)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Ngày này đã kín lịch, vui lòng chọn ngày khác.',
                style: TextStyle(color: AppColors.accent),
              ),
            ),
        ],
        if (_controller.errorMessage != null && hasSlots) ...<Widget>[
          const SizedBox(height: 10),
          _message(_controller.errorMessage!),
          if (_controller.salesFailed)
            TextButton(
              onPressed: _controller.retry,
              child: const Text('Tải lại chuyên viên'),
            ),
        ],
        if (_controller.selectedSlot != null) ...<Widget>[
          const SizedBox(height: 22),
          Text('CHUYÊN VIÊN TƯ VẤN', style: AppTextStyles.mono()),
          const SizedBox(height: 8),
          BookingSalesPicker(
            sales: _controller.sales,
            selected: _controller.selectedSales,
            loading: _controller.salesLoading,
            onSelected: _controller.selectSales,
          ),
        ],
        const SizedBox(height: 20),
        BookingFields(
          phoneController: _phoneController,
          noteController: _noteController,
          phoneError: _phoneError,
          enabled: !_controller.isSending,
          onPhoneChanged: () {
            if (_phoneError != null) {
              setState(() => _phoneError = null);
            }
          },
        ),
      ],
    );
  }

  Widget _heading(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const Expanded(
          child: Text('Đặt lịch xem', style: AppTextStyles.heading),
        ),
        Semantics(
          button: true,
          label: 'Đóng đặt lịch',
          child: IconButton(
            onPressed: _controller.isSending
                ? null
                : () => Navigator.of(context).pop(),
            icon: const Icon(LucideIcons.x, size: 20),
            tooltip: 'Đóng',
          ),
        ),
      ],
    );
  }

  Widget _loading(String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Center(child: CircularProgressIndicator()),
        const SizedBox(height: 10),
        Center(child: Text(label, style: AppTextStyles.body)),
        if (_controller.waking)
          const Center(
            child: Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Máy chủ đang khởi động…',
                style: AppTextStyles.caption,
              ),
            ),
          ),
      ],
    );
  }

  Widget _errorState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _message(_controller.errorMessage ?? 'Không thể tải lịch đặt hẹn.'),
        const SizedBox(height: 12),
        SecondaryButton(label: 'Thử lại', onPressed: _controller.retry),
      ],
    );
  }

  Widget _message(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(message, style: const TextStyle(color: AppColors.accent)),
    );
  }

  Widget _footer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (_controller.isSending && _controller.waking)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Máy chủ đang khởi động…',
                style: AppTextStyles.caption,
              ),
            ),
          _confirmButton(),
        ],
      ),
    );
  }

  Widget _confirmButton() {
    final bool enabled =
        !_controller.isSending && _controller.selectedSlot != null;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: enabled ? _confirm : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onDark,
          disabledBackgroundColor: _controller.isSending
              ? AppColors.accent
              : AppColors.stone,
          disabledForegroundColor: _controller.isSending
              ? AppColors.onDark
              : AppColors.muted,
        ),
        child: _controller.isSending
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onDark,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text('Đang gửi…'),
                ],
              )
            : const Text('Xác nhận đặt lịch'),
      ),
    );
  }

  Future<void> _confirm() async {
    final String phone = _phoneController.text;
    if (normalizeVietnamesePhone(phone) == null) {
      setState(
        () => _phoneError = 'Số điện thoại di động Việt Nam không hợp lệ.',
      );
      return;
    }
    setState(() => _phoneError = null);
    FocusScope.of(context).unfocus();
    await _controller.confirm(phone: phone, note: _noteController.text);
  }
}
