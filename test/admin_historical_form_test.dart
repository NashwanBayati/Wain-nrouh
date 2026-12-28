import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wain_nrouh/historical_places.dart';
import 'package:wain_nrouh/main.dart';

Finder field(String name) => find.byKey(Key('historical-$name'));
final upload = field('upload');
final save = field('save');

String value(WidgetTester tester, String name) =>
    tester.widget<TextField>(field(name)).controller!.text;

Future<void> openForm(WidgetTester tester, AdminHistoricalFormPage form) async {
  await tester.binding.setSurfaceSize(const Size(600, 1500));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
    home: Builder(builder: (context) => Scaffold(
      body: Center(child: TextButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<bool>(
          builder: (_) => form,
        )),
        child: const Text('OPEN ADMIN FORM'),
      )),
    )),
  ));
  await tester.tap(find.text('OPEN ADMIN FORM'));
  await tester.pumpAndSettle();
  expect(find.byType(AdminHistoricalFormPage), findsOneWidget);
}

Future<void> top(WidgetTester tester) async {
  tester.widget<ListView>(find.byType(ListView)).controller!.jumpTo(0);
  await tester.pumpAndSettle();
}

Future<void> show(WidgetTester tester, Finder target) async {
  // ListView lazily disposes offscreen items; return to the start, then
  // scroll until the requested control is actually visible.
  await top(tester);
  if (target.hitTestable().evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, 200,
      scrollable: find.descendant(of: find.byType(ListView),
          matching: find.byType(Scrollable)).first);
    await tester.pumpAndSettle();
  }
}

Future<void> fillDraft(WidgetTester tester) async {
  for (final entry in {
    'name': 'اسم تجريبي',
    'city': 'بغداد',
    'era': 'العباسي',
    'desc': 'وصف المكان',
    'image': 'https://example.test/old.jpg',
    'lat': '33.2',
    'lng': '44.2',
  }.entries) {
    await show(tester, field(entry.key));
    await tester.enterText(field(entry.key), entry.value);
  }
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  await top(tester);
}

Future<List<Map<String, dynamic>>> emptyPlaces() async => [];
XFile jpeg() => XFile.fromData(Uint8List.fromList([255, 216, 255, 0, 0]));

void main() {
  setUp(() {
    allHistoricalPlaces
      ..clear()
      ..addAll(demoHistoricalPlaces);
  });
  tearDown(() {
    allHistoricalPlaces
      ..clear()
      ..addAll(demoHistoricalPlaces);
  });

  testWidgets('upload sets URL and leaves all draft fields on same route', (tester) async {
    final pending = Completer<String?>();
    var calls = 0;
    await openForm(tester, AdminHistoricalFormPage(
      loadPlaces: emptyPlaces,
      pickPhoto: () async => jpeg(),
      uploadPhoto: (bytes, name, mime) {
        calls++;
        expect(mime, 'image/jpeg');
        expect(name, endsWith('.jpg'));
        return pending.future;
      },
    ));
    await fillDraft(tester);
    await show(tester, upload);
    await tester.tap(upload);
    await tester.pump();
    expect(tester.widget<OutlinedButton>(upload).onPressed, isNull);
    await show(tester, save);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    pending.complete('https://example.test/uploaded.jpg');
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.byType(AdminHistoricalFormPage), findsOneWidget);
    await top(tester);
    expect(value(tester, 'image'), 'https://example.test/uploaded.jpg');
    expect(value(tester, 'name'), 'اسم تجريبي');
    expect(value(tester, 'city'), 'بغداد');
    expect(value(tester, 'desc'), 'وصف المكان');
    expect(find.text('OPEN ADMIN FORM'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancel and failed image uploads preserve old URL and draft', (tester) async {
    var picks = 0;
    var uploads = 0;
    await openForm(tester, AdminHistoricalFormPage(
      loadPlaces: emptyPlaces,
      pickPhoto: () async => ++picks == 1 ? null : jpeg(),
      uploadPhoto: (_, __, ___) async { uploads++; return null; },
    ));
    await fillDraft(tester);
    await show(tester, upload);
    await tester.tap(upload);
    await tester.pumpAndSettle();
    expect(uploads, 0);
    await top(tester);
    expect(value(tester, 'image'), 'https://example.test/old.jpg');
    await show(tester, upload);
    await tester.tap(upload);
    await tester.pumpAndSettle();
    expect(uploads, 1);
    await top(tester);
    expect(value(tester, 'image'), 'https://example.test/old.jpg');
    expect(value(tester, 'name'), 'اسم تجريبي');
    expect(find.byType(AdminHistoricalFormPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid or rejected save stays in form; retry uses same id and commits once', (tester) async {
    var calls = 0;
    final ids = <String>[];
    final result = Completer<bool>();
    await openForm(tester, AdminHistoricalFormPage(
      loadPlaces: emptyPlaces,
      savePlace: (id, data) {
        calls++;
        ids.add(id);
        expect(data['name'], 'اسم تجريبي');
        expect(data['imageUrl'], 'https://example.test/old.jpg');
        return calls == 1 ? Future.value(false) : result.future;
      },
    ));
    final count = allHistoricalPlaces.length;
    await show(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.byType(AdminHistoricalFormPage), findsOneWidget);
    await fillDraft(tester);
    await show(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(allHistoricalPlaces.length, count);
    await top(tester);
    expect(value(tester, 'name'), 'اسم تجريبي');
    expect(find.byType(AdminHistoricalFormPage), findsOneWidget);
    await show(tester, save);
    await tester.tap(save);
    await tester.pump();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.tap(save);
    await tester.pump();
    expect(calls, 2);
    expect(ids[0], ids[1]);
    result.complete(true);
    await tester.pumpAndSettle();
    expect(find.byType(AdminHistoricalFormPage), findsNothing);
    expect(find.text('OPEN ADMIN FORM'), findsOneWidget);
    expect(allHistoricalPlaces.length, count + 1);
    expect(tester.takeException(), isNull);
  });

  test('curated overrides update same ID, retain attribution only if image unchanged', () {
    final original = demoHistoricalPlaces.first;
    final count = allHistoricalPlaces.length;
    final data = <String, dynamic>{
      'id': original.id,
      'name': 'عنوان معدل', 'city': original.city,
      'era': original.era, 'description': original.description,
      'imageUrl': original.imageUrl, 'lat': original.lat, 'lng': original.lng,
    };
    mergeHistoricalPlace(data);
    expect(allHistoricalPlaces.length, count);
    expect(allHistoricalPlaces.first.id, original.id);
    expect(allHistoricalPlaces.first.lat, original.lat);
    expect(allHistoricalPlaces.first.imageAsset, original.imageAsset);
    expect(allHistoricalPlaces.first.photoCredit, original.photoCredit);
    mergeHistoricalPlace({...data, 'imageUrl': 'https://example.test/new.jpg'});
    expect(allHistoricalPlaces.length, count);
    expect(allHistoricalPlaces.first.imageAsset, isNull);
    expect(allHistoricalPlaces.first.photoCredit, isEmpty);
  });
}
