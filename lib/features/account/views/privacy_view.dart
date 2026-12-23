import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/sub_page_bar.dart';

class PrivacyView extends StatelessWidget {
  const PrivacyView({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Column(
        children: <Widget>[
          SubPageBar(title: 'Quyền riêng tư'),
          Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
  );
}
