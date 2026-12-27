import 'package:flutter_test/flutter_test.dart';
import 'package:smart_skincare/main.dart';

void main() {
  testWidgets('SmartSkincare app builds', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartSkincareApp());
    expect(find.byType(SmartSkincareApp), findsOneWidget);
  });
}