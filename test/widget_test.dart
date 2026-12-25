import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wain_nrouh/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('guest can see the main choices and account verification', (tester) async {
    await tester.pumpWidget(const WainNrouhApp());
    await tester.pumpAndSettle();

    expect(find.text('وين نروح؟'), findsWidgets);
    expect(find.text('حسابي'), findsOneWidget);
    expect(find.text('المفضلة'), findsOneWidget);
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    expect(find.text('أهلاً بيك كضيف'), findsOneWidget);
    expect(find.text('إرسال رمز التحقق'), findsOneWidget);
    expect(find.text('تسجيل بسيط'), findsNothing);
    await tester.scrollUntilVisible(find.text('دخول الإدارة (الأدمن)'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('دخول الإدارة (الأدمن)'));
    await tester.pumpAndSettle();
    expect(find.text('دخول لوحة الأدمن'), findsOneWidget);
    expect(find.text('رمز الأدمن'), findsNothing);
    await tester.tap(find.text('دخول لوحة الأدمن'));
    await tester.pumpAndSettle();
    expect(find.textContaining('لا يمكن فتح لوحة الإدارة'), findsOneWidget);
  });
}
