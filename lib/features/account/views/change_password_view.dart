import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/sub_page_bar.dart';

class ChangePasswordView extends StatelessWidget {
  const ChangePasswordView({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Column(
        children: <Widget>[
          SubPageBar(title: 'Đổi mật khẩu'),
          Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
  );
}
