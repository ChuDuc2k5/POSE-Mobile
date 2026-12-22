import 'package:material_ui/material_ui.dart';

import '../../property/models/property_filters.dart';

Future<PropertyFilters?> showPropertyFilters(
  BuildContext context,
  PropertyFilters initial,
) {
  return showModalBottomSheet<PropertyFilters>(
    context: context,
    builder: (_) => const SafeArea(
      child: SizedBox(height: 180, child: Center(child: Text('Bộ lọc'))),
    ),
  );
}
