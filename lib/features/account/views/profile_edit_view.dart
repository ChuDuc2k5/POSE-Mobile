import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/sub_page_bar.dart';

class ProfileEditView extends StatelessWidget {
  const ProfileEditView({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Column(
        children: <Widget>[
          SubPageBar(title: 'Hồ sơ'),
          Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
  );
}
