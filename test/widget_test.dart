import 'package:flutter_test/flutter_test.dart';
import 'package:runway/main.dart';

void main() {
  testWidgets('RunwayApp smoke test', (WidgetTester tester) async {
    expect(RunwayApp, isNotNull);
  });
}
