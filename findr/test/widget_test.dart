
import 'package:flutter_test/flutter_test.dart';

import 'package:findr/app.dart';

void main() {
  testWidgets('App boots to splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const FindrApp());
    expect(find.text('Findr'), findsWidgets);
  });
}
