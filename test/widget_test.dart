import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_footprint/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const CarbonFootprintApp());

    // Verify that we see the home screen greeting.
    expect(find.textContaining('Hello, Google User!'), findsOneWidget);
  });
}
