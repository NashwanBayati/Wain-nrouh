import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wain_nrouh/release_safety.dart';
import 'package:wain_nrouh/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('blocking a user persists on the device and can be undone', () async {
    final store = ContentBlocks();
    await store.load();
    expect(store.blocks('ownerA'), false);
    await store.block('ownerA');
    expect(store.blocks('ownerA'), true);
    expect(store.blocks('ownerB'), false);
    final restored = ContentBlocks();
    await restored.load();
    expect(restored.blocks('ownerA'), true);
    await restored.clear();
    expect(restored.blocks('ownerA'), false);
  });

  test('public restaurant mapping preserves owner identity for blocking', () {
    final restaurant = publishedRestaurant({'id':'r','name':'مطعم','status':'published','ownerUid':'ownerA'});
    expect(restaurant?.ownerUid, 'ownerA');
    expect(restaurant?.copyWith(featured:true).ownerUid,'ownerA');
  });

  testWidgets('publishing terms require explicit consent', (tester) async {
    bool? result;
    await tester.pumpWidget(MaterialApp(home: Builder(builder:(context) => Scaffold(
      body: TextButton(onPressed: () async { result = await confirmContentRules(context); }, child: const Text('نشر')),
    ))));
    await tester.tap(find.text('نشر'));
    await tester.pumpAndSettle();
    expect(find.text('قواعد النشر'), findsOneWidget);
    expect(result, isNull);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(result,false);
    await tester.tap(find.text('نشر'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أوافق وأتابع'));
    await tester.pumpAndSettle();
    expect(result,true);
  });
}
