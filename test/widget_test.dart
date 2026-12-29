import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wain_nrouh/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appThemeMode.value = ThemeMode.dark;
    dishQuery.value = '';
  });

  testWidgets(
    'five navigation destinations preserve restaurants and evenings',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const WainNrouhApp());
      await tester.pumpAndSettle();
      expect(find.text('وين نروح؟'), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      await tester.scrollUntilVisible(find.text('وين ناكل؟'), 160, scrollable: find.byType(Scrollable).first);
      expect(find.text('وين ناكل؟'), findsOneWidget);
      await tester.tap(find.text('وين ناكل؟'));
      await tester.pumpAndSettle();
      expect(find.text('الأكلات والمطاعم'), findsOneWidget);
      expect(find.text('رجوع للاكتشاف'), findsOneWidget);
      await tester.tap(find.text('رجوع للاكتشاف'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('أمسيات'), 160, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('أمسيات'));
      await tester.pumpAndSettle();
      expect(find.text('أمسيات وفعاليات'), findsOneWidget);
    },
  );

  testWidgets('day theme has light background and readable navigation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(500, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const WainNrouhApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('صباحي'));
    await tester.pumpAndSettle();
    final navTheme = Theme.of(tester.element(find.byType(NavigationBar)))
        .navigationBarTheme;
    expect(
      Theme.of(tester.element(find.text('وين نروح؟'))).brightness,
      Brightness.light,
    );
    expect(navTheme.backgroundColor, Colors.white);
    expect(
      navTheme.labelTextStyle!
          .resolve({WidgetState.selected})!
          .color!
          .computeLuminance(),
      lessThan(0.25),
    );
  });

  testWidgets('guest can see the main choices and account verification', (
    tester,
  ) async {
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
    await tester.scrollUntilVisible(
      find.text('دخول الإدارة (الأدمن)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('دخول الإدارة (الأدمن)'));
    await tester.pumpAndSettle();
    expect(find.text('دخول الإدارة باستخدام Google'), findsOneWidget);
    expect(find.text('رمز الأدمن'), findsNothing);
    // Flutter's native test runner cannot perform OAuth. The application
    // must clearly direct native users to the configured web flow.
    expect(find.textContaining('نسخة الويب فقط'), findsOneWidget);
    final loginButton = tester.widget<FilledButton>(find.ancestor(
      of: find.text('دخول الإدارة باستخدام Google'),
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    ));
    expect(loginButton.onPressed, isNull);
  });

  testWidgets('direct admin route fails closed without verified registry role', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminPage()));
    await tester.pumpAndSettle();
    expect(find.textContaining('صلاحية الإدارة غير مؤكدة'), findsOneWidget);
    expect(find.textContaining('رسائل جديدة:'), findsNothing);
  });

  testWidgets('failed contact submission must not claim delivery', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MessageAdminPage(from: 'زائر', phone: 'test'),
    ));
    await tester.enterText(find.byType(TextField), 'رسالة اختبار');
    await tester.tap(find.text('إرسال'));
    await tester.pumpAndSettle();
    expect(find.textContaining('تعذر إرسال الرسالة'), findsOneWidget);
    expect(find.text('وصلت رسالتج للإدارة'), findsNothing);
  });

  testWidgets('outing planner opens and displays preferences without fake venues', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const WainNrouhApp());
    await tester.pumpAndSettle();
    expect(find.text('فاجئني! اختار لي'), findsOneWidget);
    expect(find.text('قائمة سهرتي'), findsOneWidget);
    await tester.tap(find.text('طلعة عائلية').first);
    await tester.pumpAndSettle();
    expect(find.text('شنو جوّك الليلة؟'), findsOneWidget);
    expect(find.text('طلعة عائلية'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('فاجئني! اختار لي'), 200, scrollable: find.byType(Scrollable).first);
    final button = tester.widget<FilledButton>(find.ancestor(of: find.text('فاجئني! اختار لي'), matching: find.byWidgetPredicate((w) => w is FilledButton)));
    expect(button.onPressed, isNull);
  });

}
