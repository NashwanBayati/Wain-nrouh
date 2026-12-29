import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wain_nrouh/historical_places.dart';
import 'package:wain_nrouh/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('curated sites have unique Iraqi coordinates and attributed decodable bundled photos', () async {
    final ids = <String>{};
    final assets = <String>{};
    expect(demoHistoricalPlaces.length, greaterThanOrEqualTo(57));
    expect(demoHistoricalPlaces.map((p) => p.governorate).toSet().length, 19);
    for (final place in demoHistoricalPlaces) {
      expect(ids.add(place.id), isTrue);
      expect(place.lat, inInclusiveRange(29.0, 38.0));
      expect(place.lng, inInclusiveRange(38.0, 49.0));
      expect(place.governorate, isNotEmpty);
      expect(assets.add(place.imageAsset!), isTrue);
      expect(place.photoCredit, isNotEmpty);
      expect(place.photoLicense, isNotEmpty);
      expect(Uri.parse(place.photoSourceUrl).host, 'commons.wikimedia.org');
      expect(Uri.parse(place.photoLicenseUrl).hasScheme, isTrue);
      expect(place.visitNote, isNotEmpty);
      final raw = await rootBundle.load(place.imageAsset!);
      final codec = await ui.instantiateImageCodec(raw.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      expect(frame.image.width, greaterThan(100));
      expect(frame.image.height, greaterThan(100));
      frame.image.dispose();
      codec.dispose();
    }
    for (var i = 1; i <= 20; i++) {
      expect(ids, contains('h$i'));
    }
  });
  testWidgets('historical catalog filters and opens an attributed local image', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const WainNrouhApp());
    await tester.pumpAndSettle();
    final entry = find.text('أماكن تاريخية');
    await tester.scrollUntilVisible(entry, 160, scrollable: find.byType(Scrollable).first);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'زقورة أور');
    await tester.pumpAndSettle();
    final landmark = find.descendant(of: find.byType(Card), matching: find.text('زقورة أور'));
    expect(landmark, findsOneWidget);
    await tester.tap(landmark);
    await tester.pumpAndSettle();
    expect(find.text('مصدر الصورة'), findsOneWidget);
    expect(find.text('ترخيص الصورة'), findsOneWidget);
    expect(find.byType(HistoricalPhoto), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
