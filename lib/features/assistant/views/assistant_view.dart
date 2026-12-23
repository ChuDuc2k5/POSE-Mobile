import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/sub_page_bar.dart';

class AssistantView extends StatelessWidget {
  const AssistantView({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Column(
        children: <Widget>[
          SubPageBar(title: 'Trợ lý AI'),
          Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
  );
}
