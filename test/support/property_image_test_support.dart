import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/property/views/widgets/property_image.dart';

Widget testPropertyImageScope({required Widget child}) {
  return PropertyImageScope(
    builder: (BuildContext context, String? url, int cacheWidth) {
      return ColoredBox(
        color: Colors.grey,
        child: Center(child: Text(url == null ? 'no-image' : 'image')),
      );
    },
    child: child,
  );
}
