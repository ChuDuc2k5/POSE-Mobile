import 'package:material_ui/material_ui.dart';

import '../models/property_detail.dart';

class GalleryView extends StatelessWidget {
  const GalleryView({super.key, required this.images, this.initialIndex = 0});

  final List<PropertyMedia> images;
  final int initialIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hình ảnh')),
      body: Center(child: Text('${images.length} hình ảnh')),
    );
  }
}
