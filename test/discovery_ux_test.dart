import 'package:flutter_test/flutter_test.dart';
import 'package:wain_nrouh/discovery.dart';
import 'package:wain_nrouh/main.dart';

void main() {
  test('Arabic categories and diacritics match existing menu data', () {
    expect(matchesDishSearch('مشاوي وكباب', ['مشويات مشكلة (مثال)']), isTrue);
    expect(matchesDishSearch('كَبَاب', ['كباب حلبي']), isTrue);
    expect(matchesDishSearch('برجر', ['برغر']), isTrue);
    expect(matchesDishSearch('قهوة ومشروبات', ['قهوة عربية']), isTrue);
    expect(matchesDishSearch('بيتزا', ['كباب حلبي']), isFalse);
    expect(matchesDishSearch('مطعم بغداد', ['مطعم', 'بغداد']), isTrue);
  });

  test('city selection only matches an explicitly recorded area', () {
    expect(matchesDiscoveryCity(null, ''), isTrue);
    expect(matchesDiscoveryCity('أربيل', 'اربيل – المركز'), isTrue);
    expect(matchesDiscoveryCity('بغداد', 'وسط المدينة (مثال)'), isFalse);
    expect(matchesDiscoveryCity('بغداد', ''), isFalse);
  });

  test('uses Baghdad day boundary, actual daily hours and unknown schedules',
      () {
    expect(
        dailyOpeningStatus(
            'يوميًا ١١:٠٠ – ٢٣:٠٠', DateTime.utc(2026, 12, 25, 8)),
        isTrue);
    expect(
        dailyOpeningStatus(
            'يوميًا 11:00 – 23:00', DateTime.utc(2026, 12, 25, 20)),
        isFalse);
    expect(
        dailyOpeningStatus(
            'يوميًا 18:00 – 02:00', DateTime.utc(2026, 12, 25, 22)),
        isTrue);
    expect(
        dailyOpeningStatus(
            'الجمعة 10:00 – 20:00', DateTime.utc(2026, 12, 25, 9)),
        isNull);
    expect(
        dailyOpeningStatus('24 ساعة', DateTime.utc(2026, 12, 25, 9)), isTrue);
  });

  test('greeting and demo city follow Baghdad, not the device clock', () {
    // 09:49 UTC = 12:49 Baghdad: afternoon, not evening.
    expect(baghdadGreeting(DateTime.utc(2026, 12, 26, 9, 49)), 'أهلاً بيك 👋');
    expect(baghdadGreeting(DateTime.utc(2026, 12, 26, 5)), 'صباح الخير ☀️');
    expect(baghdadGreeting(DateTime.utc(2026, 12, 26, 16)), 'مساء الخير 🌙');
    expect(demoRestaurants.every((r) => r.city == 'بغداد'), isTrue);
    expect(
        demoRestaurants.every(
            (r) => matchesDiscoveryCity('بغداد', r.city ?? r.area)),
        isTrue);
  });

  test(
      'published restaurant parsing rejects unpublished and invalid coordinates',
      () {
    expect(
        publishedRestaurant({'id': 'real', 'name': 'اسم', 'status': 'pending'}),
        isNull);
    final r = publishedRestaurant({
      'id': 'real',
      'name': 'اسم',
      'status': 'published',
      'area': 'بغداد',
      'lat': 120,
      'lng': 44,
      'menu': [
        {'name': 'طبق', 'price': '10000'}
      ]
    })!;
    expect(r.isDemo, isFalse);
    expect(r.lat, isNull);
    expect(r.lng, isNull);
    expect(r.menu.single.name, 'طبق');
    expect(demoRestaurants.every((r) => r.isDemo), isTrue);
    expect(demoRestaurants.first.copyWith(featured: true).isDemo, isTrue);
  });
}
