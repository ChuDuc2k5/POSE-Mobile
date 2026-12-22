import 'package:material_ui/material_ui.dart';

import '../../property/models/property_filters.dart';

class ResultsView extends StatelessWidget {
  const ResultsView({super.key, required this.filters});

  final PropertyFilters filters;

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Kết quả')));
  }
}
