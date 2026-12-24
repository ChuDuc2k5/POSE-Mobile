import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/account/views/widgets/profile_avatar.dart';

void main() {
  testWidgets('camera badge leaves the initials readable', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileAvatar(
          profile: null,
          initials: 'MA',
          size: 72,
          onCamera: () {},
        ),
      ),
    );
    await tester.pump();

    final Rect initialsRect = tester.getRect(find.text('MA'));
    final Finder badgeFinder = find.byWidgetPredicate(
      (Widget widget) =>
          widget is AnimatedContainer &&
          widget.constraints?.minWidth == 28 &&
          widget.constraints?.maxWidth == 28 &&
          widget.constraints?.minHeight == 28 &&
          widget.constraints?.maxHeight == 28,
    );
    final Rect badgeRect = tester.getRect(badgeFinder);
    final Rect touchRect = tester.getRect(
      find.bySemanticsLabel('Đổi ảnh đại diện'),
    );

    expect(badgeRect.width, closeTo(28, .01));
    expect(badgeRect.height, closeTo(28, .01));
    expect(badgeRect.overlaps(initialsRect), isFalse);
    expect(touchRect.width, greaterThanOrEqualTo(40));
    expect(touchRect.height, greaterThanOrEqualTo(40));
  });

  testWidgets('the whole camera touch area answers', (tester) async {
    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileAvatar(
          profile: null,
          initials: 'MA',
          size: 72,
          onCamera: () => taps++,
        ),
      ),
    );
    await tester.pump();

    final Rect touchRect = tester.getRect(
      find.bySemanticsLabel('Đổi ảnh đại diện'),
    );
    await tester.tapAt(touchRect.topLeft + const Offset(3, 20));
    await tester.tapAt(touchRect.center);
    await tester.tapAt(touchRect.bottomRight - const Offset(3, 20));

    expect(taps, 3);
  });
}
