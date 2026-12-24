import 'package:flutter_test/flutter_test.dart';
import 'package:wain_nrouh/main.dart';

void main() {
  testWidgets('shows the app title and main choices', (tester) async {
    await tester.pumpWidget(const WainNrouhApp());
    await tester.pumpAndSettle();

    expect(find.text('وين نروح؟'), findsWidgets);
    expect(find.text('وين ناكل؟'), findsWidgets);
    expect(find.text('اختار لي'), findsOneWidget);
  });
}
