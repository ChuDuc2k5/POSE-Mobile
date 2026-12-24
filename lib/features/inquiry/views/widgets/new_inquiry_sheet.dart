import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/property_navigation.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../account/views/widgets/account_menu_row.dart';
import '../../../messages/views/start_conversation.dart';

/// New requests go through the assistant or an advisor: the server no longer
/// takes a separate form.
Future<void> showNewInquirySheet(BuildContext context) async {
  final bool? assistant = await showAppSheet<bool>(
    context,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text('Yêu cầu tư vấn mới', style: AppTextStyles.heading),
        const SizedBox(height: 6),
        const Text(
          'Chọn cách bạn muốn chia sẻ nhu cầu.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 12),
        AccountMenuRow(
          icon: LucideIcons.sparkles,
          title: 'Trao đổi với Trợ lý AI',
          subtitle: 'Kể nhu cầu, rồi chọn gặp chuyên viên',
          onPressed: () => Navigator.of(sheet).pop(true),
        ),
        AccountMenuRow(
          icon: LucideIcons.messageCircle,
          title: 'Nhắn chuyên viên',
          subtitle: 'Mở cuộc trò chuyện trực tiếp',
          onPressed: () => Navigator.of(sheet).pop(false),
        ),
        const SizedBox(height: 16),
      ],
    ),
  );
  if (assistant == null || !context.mounted) return;
  if (assistant) {
    goToAssistant(context);
  } else {
    await startConversation(context);
  }
}
