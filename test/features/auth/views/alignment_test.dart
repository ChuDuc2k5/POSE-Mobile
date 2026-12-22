import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/app_field.dart';
import 'package:pose_mobile/features/auth/views/widgets/auth_divider.dart';

void main() {
  testWidgets('trailing link ends at the right edge of the field', (
    WidgetTester tester,
  ) async {
    final TextEditingController controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      AppField(
        label: 'Mật khẩu',
        controller: controller,
        trailingLabel: 'Quên?',
        onTrailing: () {},
      ),
    );

    expect(
      tester.getTopRight(find.text('Quên?')).dx,
      moreOrLessEquals(
        tester.getTopRight(find.byType(TextField)).dx,
        epsilon: 1,
      ),
    );
  });

  testWidgets('divider lines have equal length and reach both edges', (
    WidgetTester tester,
  ) async {
    await _pump(tester, const AuthDivider(label: 'hoặc'));

    final Rect left = tester.getRect(find.byType(Divider).first);
    final Rect right = tester.getRect(find.byType(Divider).last);
    final Rect row = tester.getRect(find.byType(AuthDivider));
    expect(left.width, moreOrLessEquals(right.width, epsilon: 1));
    expect(left.left, row.left);
    expect(right.right, moreOrLessEquals(row.right, epsilon: 1));
  });
}

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(child: SizedBox(width: 340, child: child)),
      ),
    ),
  );
}
