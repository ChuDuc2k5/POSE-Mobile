import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../messages/views/start_conversation.dart';
import '../../property/services/property_service.dart';
import '../controllers/appointment_detail_controller.dart';
import '../models/my_appointment.dart';
import '../services/appointment_service.dart';
import 'reschedule_sheet.dart';
import 'review_sheet.dart';
import 'widgets/appointment_detail_actions.dart';
import 'widgets/appointment_detail_content.dart';
import 'widgets/cancel_appointment_dialog.dart';

class AppointmentDetailView extends StatelessWidget {
  const AppointmentDetailView({super.key, required this.id, this.clock});

  final String id;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider<AppointmentDetailController>(
        create: (context) => AppointmentDetailController(
          context.read<AppointmentService>(),
          context.read<PropertyService>(),
          clock: clock,
        )..load(id),
        child: _DetailBody(id: id),
      );
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final AppointmentDetailController controller = context
        .watch<AppointmentDetailController>();
    final MyAppointment? item = controller.appointment;
    return PopScope(
      canPop: controller.change == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && context.mounted) {
          _back(context, controller.change);
        }
      },
      child: Scaffold(
        // The only text field is in the dialog above, which moves by itself.
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              SubPageBar(
                title: 'Chi tiết lịch hẹn',
                onBack: () => _back(context, controller.change),
              ),
              Expanded(
                child: controller.notFound
                    ? const _Message(text: 'Không tìm thấy lịch hẹn.')
                    : controller.loading && item == null
                    ? const Center(child: CircularProgressIndicator())
                    : item == null
                    ? _Message(
                        text: controller.error ?? 'Không thể tải lịch hẹn.',
                        retry: () => controller.load(id),
                      )
                    : RefreshIndicator(
                        onRefresh: () => controller.load(id),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          children: <Widget>[
                            if (controller.error != null)
                              _Message(
                                text: controller.error!,
                                retry: () => controller.load(id),
                              ),
                            AppointmentDetailContent(
                              item: item,
                              home: controller.home,
                              imageUrl: controller.imageUrl,
                              now: controller.clock().toUtc(),
                              onReview: () =>
                                  _showReview(context, controller, item),
                            ),
                          ],
                        ),
                      ),
              ),
              if (item != null && !controller.notFound)
                AppointmentDetailActions(
                  onMessage: () =>
                      startConversation(context, propertyId: item.propertyId),
                  onReschedule: controller.canReschedule
                      ? () => _showReschedule(context, controller, item)
                      : null,
                  onCancel: controller.canCancel
                      ? () => _showCancel(context, controller)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _back(BuildContext context, AppointmentChange? change) {
    if (context.canPop()) {
      context.pop(change);
    } else {
      context.go(AppRoutePaths.account);
    }
  }

  Future<void> _showReschedule(
    BuildContext context,
    AppointmentDetailController controller,
    MyAppointment item,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final RescheduleResult result = await showRescheduleSheet(
      context,
      item,
      service: controller.service,
      clock: controller.clock,
    );
    if (!context.mounted) return;
    if (result.moved case final MyAppointment moved) {
      controller.markMoved(moved);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Đã đổi lịch hẹn. Chuyên viên sẽ xác nhận lại.'),
        ),
      );
    } else if (result.reload) {
      await controller.load(id);
      final DateTime? now = controller.appointment?.startsAt;
      if (now != null && now != item.startsAt) {
        controller.markMoved(controller.appointment!);
      }
    }
  }

  Future<void> _showReview(
    BuildContext context,
    AppointmentDetailController controller,
    MyAppointment item,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final MyAppointment? saved = await showReviewSheet(
      context,
      item,
      controller.service,
    );
    if (saved == null || !context.mounted) return;
    controller.markReviewed(saved);
    messenger.showSnackBar(
      const SnackBar(content: Text('Cảm ơn bạn đã đánh giá.')),
    );
  }

  Future<void> _showCancel(
    BuildContext context,
    AppointmentDetailController controller,
  ) async {
    final bool? cancelled = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => CancelAppointmentDialog(controller: controller),
    );
    if (cancelled == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Đã huỷ lịch hẹn.')));
    }
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.retry});
  final String text;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(text, textAlign: TextAlign.center, style: AppTextStyles.body),
          if (retry != null)
            LinkButton(onPressed: retry, child: const Text('Thử lại')),
        ],
      ),
    ),
  );
}
