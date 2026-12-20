import 'package:flutter_test/flutter_test.dart';
import 'package:foss_pdf_manager/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FossPdfApp());
    expect(find.text('FOSS PDF Manager'), findsOneWidget);
  });
}
