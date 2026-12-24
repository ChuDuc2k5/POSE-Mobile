import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/pressable.dart';
import '../controllers/notifications_controller.dart';
import '../models/notification.dart';
import '../models/notification_target.dart';
import 'notification_actions.dart';
import 'notification_format.dart';
import 'notification_navigation.dart';
import 'notification_states.dart';
import 'widgets/notification_row.dart';

part 'notifications_view_body.dart';

class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key});

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationEntry {
  const _NotificationEntry.heading(this.label) : itemIndex = null;
  const _NotificationEntry.item(this.itemIndex) : label = null;

  final String? label;
  final int? itemIndex;
}

class _NotificationsViewState extends State<NotificationsView> {
  final ScrollController _scrollController = ScrollController();
  String? _openId;

  NotificationsController get _controller =>
      context.read<NotificationsController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_controller.hasLoaded && !_controller.isLoading) {
        unawaited(_controller.refresh());
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _header(context),
            _filters(context),
            Expanded(child: _body(context)),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final NotificationsController controller = context
        .watch<NotificationsController>();
    final bool canReadAll = controller.unreadCount > 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              'Thông báo',
              style: AppTextStyles.heading.copyWith(fontSize: 23),
            ),
          ),
          Pressable(
            enabled: canReadAll,
            child: TextButton.icon(
              onPressed: canReadAll ? () => _readAll(context) : null,
              icon: const Icon(LucideIcons.checkCheck, size: 17),
              label: const Text('Đọc tất cả'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accent,
                disabledForegroundColor: AppColors.muted,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(44, 44),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(BuildContext context) {
    final NotificationsController controller = context
        .watch<NotificationsController>();
    final List<(String, NotificationKind?)> filters =
        <(String, NotificationKind?)>[
          ('Tất cả', null),
          ('Lịch hẹn', NotificationKind.appointment),
          ('Tư vấn', NotificationKind.inquiry),
          ('Tin nhắn', NotificationKind.message),
          ('Bất động sản', NotificationKind.property),
          ('Hệ thống', NotificationKind.system),
        ];
    return SizedBox(
      height: 52,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final (String label, NotificationKind? kind) = filters[index];
          return ChoicePill(
            label: label,
            selected: controller.kind == kind,
            onPressed: () => unawaited(controller.selectKind(kind)),
          );
        },
      ),
    );
  }

  void _setOpenId(String? id) {
    if (mounted) setState(() => _openId = id);
  }
}
