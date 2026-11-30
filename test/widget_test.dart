import 'package:flutter_test/flutter_test.dart';
import 'package:markaz_sanabilul_uloom/main.dart';

void main() {
  testWidgets('Markaz Sanabilul Uloom app smoke test',
          (WidgetTester tester) async {
        // App start ചെയ്യുന്നു
        await tester.pumpWidget(const MarkazApp());

        // Initial frame complete ആകാൻ കാത്തിരിക്കുന്നു
        await tester.pumpAndSettle();

        // App crash ആകാതെ load ആയോ എന്ന് മാത്രം പരിശോധിക്കുന്നു
        expect(find.byType(MarkazApp), findsOneWidget);
      });
}