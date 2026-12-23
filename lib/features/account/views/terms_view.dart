import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/sub_page_bar.dart';

class TermsView extends StatelessWidget {
  const TermsView({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Column(
        children: <Widget>[
          SubPageBar(title: 'Điều khoản'),
          Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
  );
}
