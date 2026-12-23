import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/sub_page_bar.dart';

class PhoneVerifyView extends StatelessWidget {
  const PhoneVerifyView({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Column(
        children: <Widget>[
          SubPageBar(title: 'Xác minh số điện thoại'),
          Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
  );
}
