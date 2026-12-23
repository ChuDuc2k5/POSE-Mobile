import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/sub_page_bar.dart';

class NotificationSettingsView extends StatelessWidget {
  const NotificationSettingsView({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Column(
        children: <Widget>[
          SubPageBar(title: 'Cài đặt thông báo'),
          Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
  );
}
