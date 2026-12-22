import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/property/models/property_detail.dart';
import 'package:pose_mobile/features/property/views/gallery_view.dart';

import '../../../support/property_image_test_support.dart';

List<PropertyMedia> galleryImages(int count) {
  return <PropertyMedia>[
    for (int index = 0; index < count; index++)
      PropertyMedia(id: 'image-$index', name: 'Ảnh $index'),
  ];
}

void main() {
  testWidgets('gallery reports the last page and zooms around the tap', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final List<int> pages = <int>[];
    await tester.pumpWidget(
      testPropertyImageScope(
        child: MaterialApp(
          home: GalleryView(
            images: galleryImages(4),
            imageUrlBuilder: (String id) => id,
            onPageChanged: pages.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(-360, 0));
    await tester.pumpAndSettle();
    expect(pages, contains(1));

    await tester.tapAt(const Offset(240, 260));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(const Offset(240, 260));
    await tester.pumpAndSettle();
    final InteractiveViewer viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    expect(
      viewer.transformationController!.value.getMaxScaleOnAxis(),
      greaterThan(1),
    );
    expect(viewer.transformationController!.value.getTranslation().x, isNot(0));
  });
}
