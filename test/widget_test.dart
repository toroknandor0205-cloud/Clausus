import 'package:flutter_test/flutter_test.dart';
import 'package:clausus/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Basic smoke – providers need binding
    await tester.pumpWidget(const ClaususApp());
    // Don't assert deep UI; just ensure it builds without crash
  });
}
