import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wain_nrouh/main.dart';

void main() {
  setUp(() {
    appThemeMode.value = ThemeMode.dark;
    dishQuery.value = '';
  });

  testWidgets('five navigation destinations preserve restaurants and evenings',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const WainNrouhApp());
    await tester.pumpAndSettle();
    expect(find.text('وين نروح؟'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('وين ناكل؟'), findsOneWidget);
    await tester.tap(find.text('وين ناكل؟'));
    await tester.pumpAndSettle();
    expect(find.text('الأكلات والمطاعم'), findsOneWidget);
    expect(find.text('رجوع للاكتشاف'), findsOneWidget);
    await tester.tap(find.text('رجوع للاكتشاف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أمسيات'));
    await tester.pumpAndSettle();
    expect(find.text('أمسيات وفعاليات'), findsOneWidget);
  });

  testWidgets('day theme has light background and readable navigation',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const WainNrouhApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('صباحي'));
    await tester.pumpAndSettle();
    final navTheme =
        Theme.of(tester.element(find.byType(NavigationBar))).navigationBarTheme;
    expect(Theme.of(tester.element(find.text('وين نروح؟'))).brightness,
        Brightness.light);
    expect(navTheme.backgroundColor, Colors.white);
    expect(
        navTheme.labelTextStyle!
            .resolve({WidgetState.selected})!
            .color!
            .computeLuminance(),
        lessThan(0.25));
  });
}
