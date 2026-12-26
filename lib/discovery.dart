/// Arabic search helpers, city filtering, and restaurant hours. No network or
/// inferred user location is needed for these functions.
const discoveryCities = <String>[
  'بغداد',
  'البصرة',
  'أربيل',
  'الموصل',
  'السليمانية',
  'كركوك',
  'النجف',
  'كربلاء',
  'دهوك',
  'الناصرية',
  'الحلة',
  'العمارة',
  'الكوت',
  'الديوانية',
  'الرمادي',
  'تكريت',
  'بعقوبة',
  'السماوة',
];

const foodSearchAliases = <String, List<String>>{
  'مشاوي وكباب': ['مشاوي', 'مشويات', 'كباب', 'مشوي', 'grill', 'kebab'],
  'بيتزا': ['بيتزا', 'بتزا', 'pizza'],
  'برغر': ['برغر', 'برجر', 'همبرغر', 'burger'],
  'أكل عراقي': ['عراقي', 'دولمة', 'برياني', 'تشريب', 'مسكوف', 'قوزي'],
  'سوشي': ['سوشي', 'sushi'],
  'شاورما': ['شاورما', 'shawarma'],
  'مأكولات بحرية': ['بحري', 'سمك', 'روبيان', 'جمبري', 'مسكوف', 'seafood'],
  'باستا': ['باستا', 'معكرونة', 'مكرونة', 'سباغيتي', 'pasta'],
  'حلويات': ['حلو', 'حلويات', 'كنافة', 'بقلاوة', 'كيك', 'dessert'],
  'قهوة ومشروبات': ['قهوة', 'كافيه', 'كوفي', 'مشروبات', 'شاي', 'coffee'],
  'فطور': ['فطور', 'إفطار', 'ريوك', 'بيض', 'breakfast'],
  'مندي وريزو': ['مندي', 'ريزو', 'رز', 'برياني', 'mandi'],
  'سلطات وصحي': ['سلطة', 'سلطات', 'صحي', 'salad'],
  'ستيك': ['ستيك', 'steak'],
  'شوربات': ['شوربة', 'شوربات', 'حساء', 'soup'],
};

String normalizeSearch(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool matchesDishSearch(String query, Iterable<String> fields) {
  final q = normalizeSearch(query);
  if (q.isEmpty) return true;
  final text = fields.map(normalizeSearch).join(' ');
  for (final entry in foodSearchAliases.entries) {
    if (normalizeSearch(entry.key) == q ||
        entry.value.any((alias) => normalizeSearch(alias) == q)) {
      return entry.value.any((alias) => text.contains(normalizeSearch(alias)));
    }
  }
  return q.split(' ').every((token) => text.contains(token));
}

/// The selected city is a filter, not an estimated user GPS position. If a
/// record has no explicitly identified city, it cannot match a city's filter.
bool matchesDiscoveryCity(String? city, String recordedArea) =>
    city == null ||
    normalizeSearch(recordedArea).contains(normalizeSearch(city));

String asciiTimeDigits(String value) {
  const eastern = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  for (var i = 0; i < 10; i++) {
    value = value.replaceAll(eastern[i], '$i').replaceAll(persian[i], '$i');
  }
  return value;
}

/// Iraq time (Asia/Baghdad, UTC+3 year-round), independent of device zone.
DateTime baghdadNow([DateTime? now]) =>
    (now ?? DateTime.now()).toUtc().add(const Duration(hours: 3));

/// Greeting by Baghdad time of day, not the device clock.
String baghdadGreeting([DateTime? now]) {
  final hour = baghdadNow(now).hour;
  if (hour < 12) return 'صباح الخير ☀️';
  if (hour < 18) return 'أهلاً بيك 👋';
  return 'مساء الخير 🌙';
}

/// Returns null for missing or non-daily schedules instead of claiming a
/// business is open. Baghdad operates at UTC+3. Supports midnight rollover.
bool? dailyOpeningStatus(String hours, DateTime now) {
  final value = asciiTimeDigits(hours);
  if (RegExp(r'24\s*ساع|24\s*/\s*7').hasMatch(value)) {
    return true;
  }
  if (!normalizeSearch(value).contains('يوميا')) return null;
  final match = RegExp(r'(\d{1,2}):(\d{2})\s*[-–—]\s*(\d{1,2}):(\d{2})')
      .firstMatch(value);
  if (match == null) return null;
  final startHour = int.parse(match[1]!);
  final startMinute = int.parse(match[2]!);
  final endHour = int.parse(match[3]!);
  final endMinute = int.parse(match[4]!);
  if (startHour >= 24 ||
      endHour > 24 ||
      startMinute >= 60 ||
      endMinute >= 60 ||
      (endHour == 24 && endMinute != 0)) return null;
  final start = startHour * 60 + startMinute;
  final end = endHour * 60 + endMinute;
  if (start == end) return null;
  final baghdad = baghdadNow(now);
  final current = baghdad.hour * 60 + baghdad.minute;
  return start < end
      ? current >= start && current < end
      : current >= start || current < end;
}
