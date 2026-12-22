import 'package:material_ui/material_ui.dart';

class PropertyDetailView extends StatelessWidget {
  const PropertyDetailView({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết bất động sản')),
      body: Center(child: Text(id)),
    );
  }
}
