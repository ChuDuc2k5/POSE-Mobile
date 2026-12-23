import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/sub_page_bar.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Column(
        children: <Widget>[
          SubPageBar(title: 'Về TERAVA'),
          Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
  );
}
