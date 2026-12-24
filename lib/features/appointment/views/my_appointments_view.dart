import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/choice_tabs.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../controllers/appointment_detail_controller.dart';
import '../controllers/my_appointments_controller.dart';
import '../models/my_appointment.dart';
import '../services/appointment_service.dart';
import 'widgets/appointment_card.dart';

class MyAppointmentsView extends StatelessWidget {
  const MyAppointmentsView({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider<MyAppointmentsController>(
        create: (context) => MyAppointmentsController(
          context.read<AppointmentService>(),
          clock: clock,
        )..load(),
        child: const _AppointmentsBody(),
      );
}

class _AppointmentsBody extends StatefulWidget {
  const _AppointmentsBody();

  @override
  State<_AppointmentsBody> createState() => _AppointmentsBodyState();
}

class _AppointmentsBodyState extends State<_AppointmentsBody> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() => _loadNearEnd(context.read<MyAppointmentsController>());

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _loadNearEnd(MyAppointmentsController controller) {
    if (!_scroll.hasClients ||
        controller.loading ||
        controller.fetching ||
        controller.loadingMore ||
        controller.error != null ||
        controller.loadMoreError != null ||
        !controller.hasMore(controller.tab)) {
      return;
    }
    if (_scroll.position.extentAfter < 300) {
      controller.loadMore(controller.tab);
    }
  }

  @override
  Widget build(BuildContext context) {
    final MyAppointmentsController controller = context
        .watch<MyAppointmentsController>();
    final AppointmentListTab tab = controller.tab;
    final List<MyAppointment> items = controller.items(tab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadNearEnd(controller);
    });
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'Lịch hẹn của tôi'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: ChoiceTabs(
                labels: const <String>['Sắp tới', 'Đã qua', 'Đã huỷ'],
                selected: tab.index,
                onSelected: (value) =>
                    controller.select(AppointmentListTab.values[value]),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => controller.load(refresh: true),
                child: ListView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: <Widget>[
                    if (controller.loading && items.isEmpty)
                      ...List<Widget>.generate(3, (_) => const _CardSkeleton())
                    else if (controller.error != null && items.isEmpty)
                      _Message(
                        text: controller.error!,
                        retry: () => controller.load(refresh: true),
                      )
                    else ...<Widget>[
                      if (controller.error != null)
                        _Message(
                          text: controller.error!,
                          retry: () => controller.load(refresh: true),
                        ),
                      if (items.isEmpty)
                        _EmptyState(tab: tab)
                      else
                        ...items.asMap().entries.map(
                          (entry) => Entrance(
                            key: ValueKey(entry.value.id),
                            index: entry.key.clamp(0, 5),
                            child: AppointmentCard(
                              item: entry.value,
                              now: controller.clock().toUtc(),
                              onTap: () async {
                                final AppointmentChange? change = await context
                                    .push<AppointmentChange>(
                                      '/appointments/${entry.value.id}',
                                    );
                                if (context.mounted && change != null) {
                                  final MyAppointmentsController current =
                                      context.read<MyAppointmentsController>();
                                  if (change == AppointmentChange.cancelled) {
                                    current.markCancelled(entry.value.id);
                                  }
                                  current.load(refresh: true, silent: true);
                                }
                              },
                            ),
                          ),
                        ),
                      if (controller.loadingMore)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      if (controller.loadMoreError != null)
                        _Message(
                          text: controller.loadMoreError!,
                          retry: controller.retryMore,
                        ),
                      if (!controller.loadingMore &&
                          controller.loadMoreError == null &&
                          controller.hasMore(tab))
                        LinkButton(
                          onPressed: () => controller.loadMore(tab),
                          child: const Text('Tải thêm'),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.tab});
  final AppointmentListTab tab;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 80),
    child: Column(
      children: <Widget>[
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: AppColors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            LucideIcons.calendarDays,
            color: AppColors.accent,
            size: 30,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          switch (tab) {
            AppointmentListTab.upcoming => 'Bạn chưa có lịch xem nhà sắp tới.',
            AppointmentListTab.past => 'Chưa có lịch hẹn nào đã qua.',
            AppointmentListTab.cancelled => 'Chưa có lịch hẹn nào bị huỷ.',
          },
          textAlign: TextAlign.center,
          style: AppTextStyles.body,
        ),
        if (tab == AppointmentListTab.upcoming) ...<Widget>[
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Tìm bất động sản',
            onPressed: () => openSearch(context),
          ),
        ],
      ],
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.retry});
  final String text;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: <Widget>[
        Text(text, textAlign: TextAlign.center, style: AppTextStyles.body),
        LinkButton(onPressed: retry, child: const Text('Thử lại')),
      ],
    ),
  );
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) => Container(
    height: 120,
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: AppColors.stone,
      borderRadius: BorderRadius.circular(16),
    ),
  );
}
