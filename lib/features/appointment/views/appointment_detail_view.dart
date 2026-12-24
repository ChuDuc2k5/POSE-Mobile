import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../messages/views/start_conversation.dart';
import '../../property/services/property_service.dart';
import '../controllers/appointment_detail_controller.dart';
import '../models/my_appointment.dart';
import '../services/appointment_service.dart';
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
      canPop: !controller.changedByCancel,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && context.mounted) {
          _back(context, controller.changedByCancel);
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
                onBack: () => _back(context, controller.changedByCancel),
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
                            ),
                          ],
                        ),
                      ),
              ),
              if (item != null && !controller.notFound)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: SecondaryButton(
                          label: 'Nhắn chuyên viên',
                          onPressed: () => startConversation(
                            context,
                            propertyId: item.propertyId,
                          ),
                        ),
                      ),
                      if (controller.canCancel) ...<Widget>[
                        const SizedBox(width: 10),
                        LinkButton(
                          onPressed: () => _showCancel(context, controller),
                          child: const Text('Huỷ lịch'),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _back(BuildContext context, bool changed) {
    if (context.canPop()) {
      context.pop(changed);
    } else {
      context.go(AppRoutePaths.account);
    }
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
