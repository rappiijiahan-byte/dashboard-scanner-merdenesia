import 'package:flutter_test/flutter_test.dart';
import 'package:scanner_merdenesia/main.dart';

void main() {
  testWidgets('App should render PIN lock screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ScannerDesaApp());
    await tester.pumpAndSettle();

    // Verify the PIN lock screen is shown
    expect(find.text('Scanner Desa Merden'), findsOneWidget);
  });
}
