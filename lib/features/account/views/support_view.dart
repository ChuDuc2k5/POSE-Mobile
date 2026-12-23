import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/sub_page_bar.dart';

class SupportView extends StatelessWidget {
  const SupportView({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Column(
        children: <Widget>[
          SubPageBar(title: 'Hỗ trợ'),
          Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
  );
}
