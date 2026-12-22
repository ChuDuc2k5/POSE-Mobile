import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void openProperty(BuildContext context, String id) {
  context.push('/properties/$id');
}

void openSearch(BuildContext context, {String? query}) {
  context.push('/home/user/search', extra: query);
}

void openResults(BuildContext context, Object filters) {
  context.push('/home/user/results', extra: filters);
}

void goToAssistant(BuildContext context) {
  context.go('/user/assistant');
}

void goToMessages(BuildContext context) {
  context.go('/user/messages');
}

void goToAccount(BuildContext context) {
  context.go('/user/account');
}
