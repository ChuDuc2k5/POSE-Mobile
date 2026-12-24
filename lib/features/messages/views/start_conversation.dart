import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/property_navigation.dart';
import '../controllers/conversations_controller.dart';

bool _starting = false;
Future<void> startConversation(
  BuildContext context, {
  String? propertyId,
}) async {
  if (_starting) return;
  _starting = true;
  try {
    final item = await context.read<ConversationsController>().create(
      propertyId: propertyId,
    );
    if (!context.mounted) return;
    openConversation(context, item.id);
  } catch (error) {
    if (!context.mounted) return;
    final String message = error is ApiException && error.code == 'NO_SALES'
        ? 'Hiện chưa có chuyên viên phù hợp. Vui lòng thử lại sau.'
        : error is ApiException
        ? error.message
        : 'Không thể mở cuộc trò chuyện. Vui lòng thử lại.';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  } finally {
    _starting = false;
  }
}
