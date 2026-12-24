import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void openProperty(BuildContext context, String id) {
  context.push('/properties/$id');
}

/// Pages opened from a listing live above the tabs; a tab route pushed from
/// there would build the whole tab bar a second time.
bool _insideTabs(BuildContext context) {
  return StatefulNavigationShell.maybeOf(context) != null;
}

void openSearch(BuildContext context, {String? query}) {
  context.push(
    _insideTabs(context) ? '/home/user/search' : '/search',
    extra: query,
  );
}

void openResults(BuildContext context, Object filters) {
  context.push(
    _insideTabs(context) ? '/home/user/results' : '/results',
    extra: filters,
  );
}

void goToAssistant(BuildContext context) {
  context.go('/user/assistant');
}

void openConversation(BuildContext context, String id) {
  context.push('/conversations/$id');
}

void openAppointment(BuildContext context, String id) {
  context.push('/appointments/$id');
}

void goToMessages(BuildContext context) {
  context.go('/user/messages');
}

void goToAccount(BuildContext context) {
  context.go('/user/account');
}
