import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../controllers/chat_controller.dart';
import '../../models/chat_models.dart';

class ChatActionCard extends StatefulWidget {
  const ChatActionCard({
    super.key,
    required this.action,
    required this.controller,
    this.clock,
  });

  final ChatAction action;
  final ChatController controller;
  final DateTime Function()? clock;

  @override
  State<ChatActionCard> createState() => _ChatActionCardState();
}

class _ChatActionCardState extends State<ChatActionCard> {
  bool _working = false;
  bool? _pressedConfirm;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  ChatActionState get _state {
    if (_working || widget.action.state == ChatActionState.working) {
      return ChatActionState.working;
    }
    final DateTime? expiresAt = widget.action.expiresAt;
    if (expiresAt != null && !expiresAt.isAfter(_now)) {
      if (widget.action.state == ChatActionState.pending ||
          widget.action.state == ChatActionState.failed) {
        return ChatActionState.expired;
      }
    }
    return widget.action.state;
  }

  Future<void> _run(bool confirm) async {
    if (_working) return;
    setState(() {
      _working = true;
      _pressedConfirm = confirm;
    });
    try {
      if (confirm) {
        await widget.controller.confirmAction(widget.action.id);
      } else {
        await widget.controller.cancelAction(widget.action.id);
      }
    } finally {
      if (mounted) {
        setState(() {
          _working = false;
          _pressedConfirm = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ChatActionState state = _state;
    final bool working = state == ChatActionState.working;
    final bool failed = state == ChatActionState.failed;
    final String? result = switch (state) {
      ChatActionState.confirmed => widget.action.message ?? 'Đã xác nhận',
      ChatActionState.cancelled => widget.action.message ?? 'Đã huỷ',
      ChatActionState.expired => widget.action.message ?? 'Yêu cầu đã hết hạn',
      _ => null,
    };
    final Color resultColor = switch (state) {
      ChatActionState.confirmed => AppColors.success,
      ChatActionState.cancelled => AppColors.muted,
      _ => AppColors.accent,
    };
    return AnimatedContainer(
      duration: AppMotion.duration(context, AppMotion.fast),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'CẦN XÁC NHẬN',
            style: AppTextStyles.mono(color: AppColors.accent),
          ),
          const SizedBox(height: 6),
          Text(
            widget.action.summary,
            style: AppTextStyles.body.copyWith(color: AppColors.ink),
          ),
          if (failed) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _failureMessage(widget.action.message),
              style: AppTextStyles.label.copyWith(color: AppColors.accent),
            ),
          ],
          const SizedBox(height: 12),
          _ChangingContent(
            showChoices:
                state == ChatActionState.pending ||
                state == ChatActionState.failed ||
                working,
            result: result,
            resultColor: resultColor,
            resultIcon: _resultIcon(state),
            unknownWorking: working && _pressedConfirm == null,
            confirmLoading: working && _pressedConfirm == true,
            cancelLoading: working && _pressedConfirm == false,
            onConfirm: working ? null : () => _run(true),
            onCancel: working ? null : () => _run(false),
          ),
        ],
      ),
    );
  }

  String _failureMessage(String? serverMessage) {
    if (serverMessage == null || serverMessage.trim().isEmpty) {
      return 'Chưa thực hiện được. Vui lòng thử lại.';
    }
    return 'Chưa thực hiện được. Vui lòng thử lại.\n$serverMessage';
  }

  IconData _resultIcon(ChatActionState state) {
    return switch (state) {
      ChatActionState.confirmed => LucideIcons.checkCircle2,
      ChatActionState.cancelled => LucideIcons.circleX,
      ChatActionState.expired => LucideIcons.clock3,
      _ => LucideIcons.circleAlert,
    };
  }
}

class _ChangingContent extends StatelessWidget {
  const _ChangingContent({
    required this.showChoices,
    required this.result,
    required this.resultColor,
    required this.resultIcon,
    required this.unknownWorking,
    required this.confirmLoading,
    required this.cancelLoading,
    required this.onConfirm,
    required this.onCancel,
  });

  final bool showChoices;
  final String? result;
  final Color resultColor;
  final IconData resultIcon;
  final bool unknownWorking;
  final bool confirmLoading;
  final bool cancelLoading;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (showChoices) {
      child = Column(
        key: const ValueKey<String>('action-choices'),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: PrimaryButton(
                  label: 'Xác nhận',
                  loading: confirmLoading,
                  onPressed: onConfirm,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SecondaryButton(
                  label: 'Huỷ',
                  loading: cancelLoading,
                  onPressed: onCancel,
                ),
              ),
            ],
          ),
          if (unknownWorking)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      );
    } else if (result != null) {
      child = _ActionResult(
        key: const ValueKey<String>('action-result'),
        icon: resultIcon,
        message: result!,
        color: resultColor,
      );
    } else {
      child = const Center(
        key: ValueKey<String>('action-working'),
        child: SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return AnimatedSize(
      duration: AppMotion.duration(context, AppMotion.fast),
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: AppMotion.duration(context, AppMotion.fast),
        layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) =>
            Stack(
              alignment: Alignment.topCenter,
              children: <Widget>[...previousChildren, ?currentChild],
            ),
        child: child,
      ),
    );
  }
}

class _ActionResult extends StatelessWidget {
  const _ActionResult({
    super.key,
    required this.icon,
    required this.message,
    required this.color,
  });

  final IconData icon;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: AppTextStyles.label.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
