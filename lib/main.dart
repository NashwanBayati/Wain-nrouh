import 'dart:async';
import 'dart:convert';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:url_launcher/url_launcher.dart';

import 'historical_places.dart';
import 'discovery.dart';

import 'firebase_service.dart';
import 'guest_favorites_store.dart';
import 'logo_data.dart';
import 'release_safety.dart';

/// «وين نروح» — دليل مطاعم وأماكن وأمسيات.
/// النسخة الأساسية: بيانات تجريبية موسومة بوضوح، تُستبدل لاحقًا ببيانات حقيقية
/// من لوحة إدارة / قاعدة بيانات.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.init();
  await contentBlocks.load();
  runApp(const WainNrouhApp());
}

// ثيم صباحي وليلي، والذهبي يلمع بالاثنين
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.dark);
bool get _dark => appThemeMode.value == ThemeMode.dark;
Color get kDarkGold => _dark ? const Color(0xFFE8C766) : const Color(0xFF6E5510);
const Color kGold = Color(0xFFD4AF37);
Color get kLightGold => _dark ? const Color(0xFF2A2410) : const Color(0xFFF7EBC8);
Color get kInk => _dark ? const Color(0xFFF5EFE0) : const Color(0xFF111111);
Color get kCard => _dark ? const Color(0xFF1E1E1E) : Colors.white;
Color get kBg => _dark ? const Color(0xFF0D0D0D) : const Color(0xFFFFFDF7);
Color get kMuted => _dark ? const Color(0xFFCFC7B0) : const Color(0xFF3F382A);
const LinearGradient kShinyGold = LinearGradient(
  colors: [Color(0xFF8A6D1F), Color(0xFFD4AF37), Color(0xFFFFE9A8), Color(0xFFD4AF37), Color(0xFF8A6D1F)],
  begin: Alignment.topRight, end: Alignment.bottomLeft,
);

ThemeData _appTheme(bool dark) {
  final ink = dark ? const Color(0xFFF5EFE0) : const Color(0xFF17140D);
  final muted = dark ? const Color(0xFFCFC7B0) : const Color(0xFF534A38);
  final accent = dark ? const Color(0xFFE8C766) : const Color(0xFF6E5510);
  final card = dark ? const Color(0xFF1E1E1E) : Colors.white;
  final bg = dark ? const Color(0xFF0D0D0D) : const Color(0xFFFFFDF7);
  final scheme = ColorScheme.fromSeed(
    brightness: dark ? Brightness.dark : Brightness.light,
    seedColor: accent, primary: accent, onPrimary: dark ? Colors.black : Colors.white,
    surface: card, onSurface: ink, onSurfaceVariant: muted,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: bg,
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    appBarTheme: AppBarTheme(backgroundColor: bg, foregroundColor: ink, elevation: 0, centerTitle: true),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card, indicatorColor: kGold,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
        color: states.contains(WidgetState.selected) ? ink : muted,
        fontSize: 12, fontWeight: states.contains(WidgetState.selected) ? FontWeight.bold : FontWeight.normal)),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
        color: states.contains(WidgetState.selected) ? Colors.black : accent)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: card, selectedColor: kGold, side: BorderSide(color: accent),
      labelStyle: TextStyle(color: ink), secondaryLabelStyle: const TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
      checkmarkColor: Colors.black,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: card, hintStyle: TextStyle(color: muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: accent)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: accent)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: accent, width: 2)),
    ),
  );
}

class WainNrouhApp extends StatelessWidget {
  const WainNrouhApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) => MaterialApp(
      themeMode: mode,
      title: 'وين نروح',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _appTheme(false),
      darkTheme: _appTheme(true),
      home: const HomeShell(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// البيانات التجريبية (أمثلة للعرض فقط — ليست مطاعم حقيقية)
// ---------------------------------------------------------------------------

class MenuItem {
  const MenuItem(this.name, this.price, {this.description = '', this.photoUrl});
  final String name;
  final String description;
  final String price;
  final String? photoUrl;
}

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.cuisine,
    required this.area,
    required this.description,
    required this.priceLevel,
    required this.hasDelivery,
    required this.familyFriendly,
    required this.hours,
    required this.phone,
    required this.menu,
    required this.tags,
    this.featured = false,
    this.ownerUid,
    this.isDemo = false,
    this.city,
    this.lat,
    this.lng,
    this.photoUrl,
    this.validUntil,
    this.galleryUrls = const [],
    this.hasEvenings = false,
    this.groupsFriendly = false,
    this.hasParking = false,
    this.kidsFriendly = false,
    this.outdoorSeating = false,
    this.hasBooking = false,
  });

  final String id;
  final String? ownerUid;
  final String name;
  final String cuisine;
  final String area;
  final String description;
  final String priceLevel;
  final bool hasDelivery;
  final bool familyFriendly;
  final String hours;
  final String phone;
  final List<MenuItem> menu;
  final List<String> tags;
  final bool featured;
  final bool isDemo;
  final String? city;
  final double? lat;
  final double? lng;
  final String? photoUrl;
  final List<String> galleryUrls; // حتى ١٠ صور
  final bool hasEvenings; // هل توجد أمسيات في المطعم
  final bool groupsFriendly;
  final bool hasParking;
  final bool kidsFriendly;
  final bool outdoorSeating;
  final bool hasBooking;
  final DateTime? validUntil; // مدى الصلاحية يحدده الأدمن
  bool get isExpired => validUntil != null && DateTime.now().isAfter(validUntil!);

  Restaurant copyWith({bool? featured, DateTime? validUntil}) => Restaurant(
        id: id, name: name, cuisine: cuisine, area: area,
        description: description, priceLevel: priceLevel,
        hasDelivery: hasDelivery, familyFriendly: familyFriendly,
        hours: hours, phone: phone, menu: menu, tags: tags,
        featured: featured ?? this.featured, ownerUid: ownerUid, isDemo: isDemo, city: city,
        lat: lat, lng: lng, photoUrl: photoUrl, galleryUrls: galleryUrls, hasEvenings: hasEvenings, groupsFriendly: groupsFriendly, hasParking: hasParking, kidsFriendly: kidsFriendly, outdoorSeating: outdoorSeating, hasBooking: hasBooking, validUntil: validUntil ?? this.validUntil,
      );
}

class Evening {
  const Evening({
    required this.id,
    required this.title,
    required this.place,
    required this.dateLabel,
    required this.timeLabel,
    required this.type,
    required this.description,
    this.galleryUrls = const [],
  });

  final String id;
  final String title;
  final String place;
  final String dateLabel;
  final String timeLabel;
  final String type;
  final String description;
  final List<String> galleryUrls; // حتى ٥ صور
}

const List<Restaurant> demoRestaurants = [
  Restaurant(
    id: 'r1', isDemo: true,
    name: 'مطعم المثال العراقي',
    cuisine: 'عراقي',
    area: 'وسط المدينة (مثال)', city: 'بغداد',
    description: 'مثال للعرض: مشويات ودولمة وبرياني بأجواء عائلية.',
    priceLevel: 'متوسطة',
    hasDelivery: true,
    familyFriendly: true,
    hours: 'يوميًا 11:00 – 23:00',
    phone: '0000 0000000',
    menu: [
      MenuItem('مشويات مشكلة (مثال)', '—', photoUrl: 'https://kababerbil.ae/assets/Gemini_Generated_Image_7e60rl7e60rl7e60.png'),
      MenuItem('دولمة (مثال)', '—', photoUrl: 'https://www.therecipepassport.com/assets/recipes/iraqi-dolma.webp'),
      MenuItem('تشريب لحم (مثال)', '—', photoUrl: 'https://i.pinimg.com/originals/a4/04/4a/a4044ac76a047a35fa6346e322990bde.jpg'),
    ],
    tags: ['عراقي', 'عائلي', 'توصيل'], lat: 33.3152, lng: 44.3661,
    photoUrl: 'https://fnb.com-photos.com/25306/al-tanoor-iraqi-restaurant-AF1QipMXFUUSRcZg1URLoL0l4KXfKmiBNwuLwHHKdyKT.jpg',
    galleryUrls: [
      'https://fnb.com-photos.com/25306/al-tanoor-iraqi-restaurant-AF1QipMXFUUSRcZg1URLoL0l4KXfKmiBNwuLwHHKdyKT.jpg',
      'https://kababerbil.ae/assets/Gemini_Generated_Image_7e60rl7e60rl7e60.png',
      'https://www.therecipepassport.com/assets/recipes/iraqi-dolma.webp',
      'https://i.pinimg.com/originals/a4/04/4a/a4044ac76a047a35fa6346e322990bde.jpg',
      'https://rs-menus-api.roocdn.com/images/7a126a47-6945-4600-ab74-332fe0b32929/image.jpeg?width=1200&height=630&fit=crop',
    ],
  ),
  Restaurant(
    id: 'r2', isDemo: true,
    name: 'مطعم المثال الشرقي',
    cuisine: 'شرقي',
    area: 'الحي التجاري (مثال)', city: 'بغداد',
    description: 'مثال للعرض: مقبلات ومشاوي وحلويات شرقية.',
    priceLevel: 'متوسطة',
    hasDelivery: false,
    familyFriendly: true,
    hours: 'يوميًا 12:00 – 22:00',
    phone: '0000 0000000',
    menu: [
      MenuItem('مقبلات مشكلة (مثال)', '—', photoUrl: 'https://imgrosetta.yemek.com/file/307706/307706-1280xauto.jpg'),
      MenuItem('كباب حلبي (مثال)', '—', photoUrl: 'https://www.sajway.com/blog/wp-content/uploads/2022/04/Best-Grill-restaurant-in-Abu-Dhabi.jpeg'),
      MenuItem('كنافة (مثال)', '—', photoUrl: 'https://www.mashed.com/img/gallery/the-98-most-unhealthy-foods-in-the-world/baklava-1645477921.sm.webp'),
    ],
    tags: ['شرقي', 'عائلي'], lat: 33.3250, lng: 44.3800,
    photoUrl: 'https://service.campaigndelivery.cn/template/images/2026-03-26/4fd3f5fed2d59efc8c49d0bb97b85ad9/17983174035f870fdde58cc8644fb718.jpg',
    galleryUrls: [
      'https://service.campaigndelivery.cn/template/images/2026-03-26/4fd3f5fed2d59efc8c49d0bb97b85ad9/17983174035f870fdde58cc8644fb718.jpg',
      'https://www.meatrecipescorner.com/wp-content/uploads/2026/12/chicken-shawarma-serving.webp',
      'https://imgrosetta.yemek.com/file/307706/307706-1280xauto.jpg',
      'https://www.sajway.com/blog/wp-content/uploads/2022/04/Best-Grill-restaurant-in-Abu-Dhabi.jpeg',
      'https://www.mashed.com/img/gallery/the-98-most-unhealthy-foods-in-the-world/baklava-1645477921.sm.webp',
    ],
  ),
  Restaurant(
    id: 'r3', isDemo: true,
    name: 'كافيه المثال الذهبي',
    cuisine: 'كافيه',
    area: 'قرب النهر (مثال)', city: 'بغداد',
    description: 'مثال للعرض: قهوة وحلويات وقعدة هادئة.',
    priceLevel: 'مناسبة',
    hasDelivery: true,
    familyFriendly: false,
    hours: 'يوميًا 08:00 – 22:00',
    phone: '0000 0000000',
    menu: [
      MenuItem('قهوة عربية (مثال)', '—', photoUrl: 'https://clearviewinteriors.ae/wp-content/uploads/2022/09/latte-coffee-cup-min-scaled.jpg'),
      MenuItem('كيك اليوم (مثال)', '—', photoUrl: 'https://cafe-image.com/wp-content/uploads/2026/01/588f5dc5c85286438783f2302a488dbe-2-1024x683.jpg'),
    ],
    tags: ['كافيه', 'توصيل', 'هادئ'], lat: 33.3050, lng: 44.3500,
    photoUrl: 'https://design-milk.com/images/2025/08/Adean-Studios-Cafe-Goldie-West-Hollywood-01.jpg',
    galleryUrls: [
      'https://design-milk.com/images/2025/08/Adean-Studios-Cafe-Goldie-West-Hollywood-01.jpg',
      'https://clearviewinteriors.ae/wp-content/uploads/2022/09/latte-coffee-cup-min-scaled.jpg',
      'https://cafe-image.com/wp-content/uploads/2026/01/588f5dc5c85286438783f2302a488dbe-2-1024x683.jpg',
      'https://hiramatsurestaurant.jp/michelangelo/assets/img/common/imgShopInfo.jpg',
      'https://www.tabeeb.ae/storage/posts/arabic-coffee-health-antioxidants-in-the-gahwa-culture-featured-iyoubyjo.jpg',
    ],
  ),
  Restaurant(
    id: 'r4', isDemo: true,
    name: 'مطعم مثال العائلة',
    cuisine: 'عالمي',
    area: 'الحي السكني (مثال)', city: 'بغداد',
    description: 'مثال للعرض: أطباق عالمية وخيارات للأطفال.',
    priceLevel: 'مناسبة',
    hasDelivery: true,
    familyFriendly: true,
    hours: 'يوميًا 10:00 – 22:00',
    phone: '0000 0000000',
    menu: [
      MenuItem('برغر (مثال)', '—', photoUrl: 'https://assets.itraveljerusalem.com/wp-content/uploads/2018/01/rst-burgers-bar-rova-7.jpg'),
      MenuItem('باستا (مثال)', '—', photoUrl: 'https://cookcraftandcreate.com/wp-content/smush-webp/2025/06/homemade-pasta-night-683x1024.jpg.webp'),
      MenuItem('وجبة أطفال (مثال)', '—', photoUrl: 'https://cdn.shopify.com/s/files/1/0705/3885/4643/files/Family_Pizza_Night.jpg?v=1772164310'),
    ],
    tags: ['عائلي', 'توصيل'], lat: 33.3400, lng: 44.4000,
    photoUrl: 'https://lesregimes.fr/wp-content/uploads/2026/11/salle-de-restaurant-familial-eclairee-en-debut-de-soiree-1-scaled.webp',
    galleryUrls: [
      'https://lesregimes.fr/wp-content/uploads/2026/11/salle-de-restaurant-familial-eclairee-en-debut-de-soiree-1-scaled.webp',
      'https://cdn.shopify.com/s/files/1/0705/3885/4643/files/Family_Pizza_Night.jpg?v=1772164310',
      'https://assets.itraveljerusalem.com/wp-content/uploads/2018/01/rst-burgers-bar-rova-7.jpg',
      'https://cookcraftandcreate.com/wp-content/smush-webp/2025/06/homemade-pasta-night-683x1024.jpg.webp',
      'https://img.magnific.com/fotos-premium/vista-lado-ensalada-deliciosa-que-encuentra-mesa-cafeteria_926199-2710870.jpg',
    ],
  ),
];

const List<Evening> demoEvenings = [
  Evening(
    id: 'e1',
    title: 'أمسية موسيقية (مثال للعرض)',
    place: 'مطعم المثال العراقي',
    dateLabel: 'الجمعة القادمة',
    timeLabel: '19:00 – 22:00',
    type: 'موسيقى وعشاء',
    description: 'مثال: أمسية عود مع عشاء شرقي. الحجز بالتواصل مع المكان.',
    galleryUrls: [
      'https://cdn.grandranker.com/articles/where-to-find-live-music-in-aberdeen-content-2-1786592807.jpg',
      'https://9cnews.com/wp-content/uploads/2026/02/GM_Ramadan-2025-8.jpg',
      'https://cdn.grandranker.com/articles/how-often-do-bistros-host-music-a-practical-guide-content-1-1786541775.jpg',
      'https://mds-assets.marriott.com/cdn-cgi/image/f=auto/cms-platform-for-marriott/cunjw-events-calendar/candle-glow-dinner.png',
      'https://the-gardens.websitetl.workers.dev/images/home-hero.webp',
    ],
  ),
  Evening(
    id: 'e2',
    title: 'ليلة حلويات وقهوة (مثال للعرض)',
    place: 'كافيه المثال الذهبي',
    dateLabel: 'السبت القادم',
    timeLabel: '17:00 – 20:00',
    type: 'كافيه',
    description: 'مثال: تذوّق حلويات جديدة مع قهوة عربية.',
    galleryUrls: [
      'https://www.foodtodayeg.com/Content/Upload/large/220228141216347639737.jpg',
      'https://ur2h9smi.turpal.com/media/62Rzfo4g8buKV3Aiouef5P920dE2MhWoDW63ddeP.webp',
      'https://cdn.wallpapersafari.com/50/42/lYhKiy.jpg',
      'https://pbcdn1.podbean.com/imglogo/image-logo/12278397/photo-1586015944811-393c1e7440f6.jpg',
      'https://getryce.app/assets/recipes/mideast-baklava-69ed3b3019.webp',
    ],
  ),
  Evening(
    id: 'e3',
    title: 'عشاء عائلي خاص (مثال للعرض)',
    place: 'مطعم مثال العائلة',
    dateLabel: 'الأحد القادم',
    timeLabel: '18:00 – 21:00',
    type: 'عائلي',
    description: 'مثال: قائمة عائلية بسعر خاص للأطفال.',
    galleryUrls: [
      'https://media-production.lp-cdn.com/cdn-cgi/image/format=auto,quality=85/https://media-production.lp-cdn.com/media/e83c6af0-fad2-4903-82cd-5b14dae6b54f',
      'https://cache.marriott.com/is/image/marriotts7prod/mc-hktmk-family-dining-at-go-10875-28989:Wide-Hor?wid=1336&fit=constrain',
      'https://api.dwumapos.com/demo/restaurant/privatedining.jpg',
      'https://dreamlifedecor.com/wp-content/uploads/2025/09/stylish_dining_room_candles_dwr1d.jpg',
      'https://yfldquclkfrcbgiwpjqe.supabase.co/storage/v1/object/public/places-photos/places/ChIJiZsTTw_AUTARf9YwKE7JkKA.jpg',
    ],
  ),
];


// بيانات قابلة للإدارة من لوحة الأدمن (تجريبية محلياً قبل ربط قاعدة بيانات)
final List<Restaurant> allRestaurants = List.of(demoRestaurants);
Iterable<Restaurant> get visibleRestaurants => allRestaurants.where((r) => !contentBlocks.blocks(r.ownerUid));

String _textField(dynamic value, [String fallback = '']) =>
    value is String && value.trim().isNotEmpty ? value.trim() : fallback;

List<String> _strings(dynamic value) => value is List
    ? value.whereType<String>().where((s) => s.trim().isNotEmpty).toList()
    : const [];

DateTime? _publishedDate(dynamic value) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  try { final result = value?.toDate(); return result is DateTime ? result : null; }
  catch (_) { return null; }
}

Restaurant? publishedRestaurant(Map<String, dynamic> data) {
  final id = _textField(data['id']);
  final name = _textField(data['name']);
  if (id.isEmpty || name.isEmpty || data['status'] != 'published') return null;
  final rawLat = data['lat'], rawLng = data['lng'];
  final hasCoordinates = rawLat is num && rawLng is num && rawLat.isFinite && rawLng.isFinite &&
      rawLat >= -90 && rawLat <= 90 && rawLng >= -180 && rawLng <= 180;
  final rawMenu = data['menu'];
  return Restaurant(
    id: id, ownerUid: _textField(data['ownerUid']).isEmpty ? null : _textField(data['ownerUid']), name: name, cuisine: _textField(data['cuisine'], 'مطعم'),
    area: _textField(data['area']), city: _textField(data['city']).isEmpty ? null : _textField(data['city']), description: _textField(data['description']),
    priceLevel: _textField(data['priceLevel'], 'غير محدد'), hours: _textField(data['hours'], 'غير محدد'),
    phone: _textField(data['phone']), tags: _strings(data['tags']),
    hasDelivery: data['hasDelivery'] == true, familyFriendly: data['familyFriendly'] == true,
    hasEvenings: data['hasEvenings'] == true, groupsFriendly: data['groupsFriendly'] == true,
    hasParking: data['hasParking'] == true, kidsFriendly: data['kidsFriendly'] == true,
    outdoorSeating: data['outdoorSeating'] == true, hasBooking: data['hasBooking'] == true,
    featured: data['featured'] == true,
    lat: hasCoordinates ? rawLat.toDouble() : null,
    lng: hasCoordinates ? rawLng.toDouble() : null,
    photoUrl: _textField(data['photoUrl']).isEmpty ? null : _textField(data['photoUrl']),
    galleryUrls: _strings(data['galleryUrls']).take(10).toList(),
    validUntil: _publishedDate(data['validUntil']),
    menu: rawMenu is List ? rawMenu.whereType<Map>().where((m) => _textField(m['name']).isNotEmpty).map((m) => MenuItem(
      _textField(m['name']), _textField(m['price'], '—'), description: _textField(m['description']),
      photoUrl: _textField(m['photoUrl']).isEmpty ? null : _textField(m['photoUrl']),
    )).toList() : const [],
  );
}

/// Existing read-only Firebase query; if no published records can be loaded,
/// preserve clearly marked examples (never fabricate real data).
Future<void> refreshPublishedRestaurants() async {
  try {
    final rows = await FirebaseService.loadPublishedRestaurants().timeout(const Duration(seconds: 8));
    final published = rows.map(publishedRestaurant).whereType<Restaurant>().toList();
    if (published.isEmpty) return;
    allRestaurants.removeWhere((r) => r.isDemo || published.any((p) => p.id == r.id));
    allRestaurants.addAll(published);
  } catch (_) { /* The examples remain available offline, visibly labelled. */ }
}

// Local Material icons are category illustrations, never restaurant photos.
const foodCategories = <(String, IconData)>[
  ('مشاوي وكباب', Icons.outdoor_grill), ('بيتزا', Icons.local_pizza),
  ('برغر', Icons.lunch_dining), ('أكل عراقي', Icons.rice_bowl),
  ('سوشي', Icons.set_meal), ('شاورما', Icons.kebab_dining),
  ('مأكولات بحرية', Icons.phishing), ('باستا', Icons.ramen_dining),
  ('حلويات', Icons.cake_outlined), ('قهوة ومشروبات', Icons.coffee_outlined),
  ('فطور', Icons.breakfast_dining), ('مندي وريزو', Icons.dinner_dining),
  ('سلطات وصحي', Icons.eco_outlined), ('ستيك', Icons.restaurant),
  ('شوربات', Icons.soup_kitchen),
];

bool? restaurantOpenStatus(Restaurant r) => dailyOpeningStatus(r.hours, DateTime.now());
bool isOpenNow(Restaurant r) => restaurantOpenStatus(r) == true;

Iterable<String> _restaurantSearchFields(Restaurant r) sync* {
  yield r.name; yield r.cuisine; yield r.area; yield r.description;
  if (r.city != null) { yield r.city!; }
  yield* r.tags;
  for (final item in r.menu) { yield item.name; yield item.description; }
}

bool _matchesRestaurant(Restaurant r, String query, String? city) =>
    !r.isExpired && matchesDiscoveryCity(city, r.city ?? r.area) &&
    matchesDishSearch(query, _restaurantSearchFields(r));

int _compareRestaurants(Restaurant a, Restaurant b) {
  final distance = (distanceKm(a) ?? double.infinity).compareTo(distanceKm(b) ?? double.infinity);
  if (distance != 0) return distance;
  return (b.featured ? 1 : 0).compareTo(a.featured ? 1 : 0);
}

final ValueNotifier<String> dishQuery = ValueNotifier('');

// موقع المستخدم الحالي (بإذنه) حتى نرتب الأقرب إليه
double? userLat;
double? userLng;

double? distanceKm(Restaurant r) {
  if (r.isDemo || userLat == null || userLng == null || r.lat == null || r.lng == null) return null;
  return Geolocator.distanceBetween(userLat!, userLng!, r.lat!, r.lng!) / 1000;
}

Future<bool> requestUserLocation() async {
  try {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) return false;
    final pos = await Geolocator.getCurrentPosition();
    userLat = pos.latitude;
    userLng = pos.longitude;
    // Nearby discovery uses the device location in memory; no background or profile tracking.
    return true;
  } catch (_) {
    return false;
  }
}

class AdminMessage {
  AdminMessage(this.from, this.phone, this.text,
      {this.id, this.read = false, this.replyText = ''});
  final String? id;
  final String from; final String phone; final String text;
  bool read; String replyText;
}

class RestaurantSubmission {
  RestaurantSubmission(this.restaurant, this.ownerPhone, {this.status = 'قيد المراجعة'});
  final Restaurant restaurant; final String ownerPhone; String status;
}

class AdRequest {
  AdRequest(this.restaurantName, this.ownerPhone, this.details, {this.status = 'قيد المراجعة'});
  final String restaurantName; final String ownerPhone; final String details; String status;
}

class SubscriptionSettings {
  int freeMonths = 6;
  String price = 'يُحدد لاحقاً';
  String paymentNote = 'الدفع بالتواصل مع الإدارة داخل التطبيق أو عبر فيسبوك / إنستغرام.';
  String facebookUrl = '';
  String instagramUrl = '';
}

final subscriptionSettings = SubscriptionSettings();
final List<AdminMessage> adminMessages = [
  AdminMessage('زائر (مثال)', '07xxxxxxxxx', 'مثال: عندي اقتراح لمطعم جديد.'),
];
final List<RestaurantSubmission> restaurantSubmissions = [];
final List<AdRequest> adRequests = [];

// ---------------------------------------------------------------------------
// الهيكل الرئيسي والتنقل
// ---------------------------------------------------------------------------


class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
        valueListenable: appThemeMode,
        builder: (context, mode, _) => SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.light, label: Text('صباحي'), icon: Icon(Icons.light_mode_outlined)),
            ButtonSegment(value: ThemeMode.dark, label: Text('ليلي'), icon: Icon(Icons.dark_mode_outlined)),
          ],
          selected: {mode},
          onSelectionChanged: (v) => appThemeMode.value = v.first,
        ),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  int _discoverySection = 0; // 0=discover, 1=food, 2=events
  String? _city;
  final _restaurantLoad = refreshPublishedRestaurants();
  final Set<String> _favRestaurants = {};
  final Set<String> _favEvenings = {};
  final _guestFavoritesStore = GuestFavoritesStore();
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<void>? _profileSubscription;
  String? _favoritesUid;
  int _favoriteEpoch = 0;
  bool _favoritesReady = false;
  bool _favoriteSaving = false;

  void _onBlockChanged() { if (mounted) setState(() {}); }
  @override
  void initState() {
    super.initState();
    contentBlocks.addListener(_onBlockChanged);
    _authSubscription = FirebaseService.authChanges.listen((_) => _loadFavorites());
    _profileSubscription = FirebaseService.profileChanges.listen((_) => _loadFavorites());
    _loadFavorites();
  }

  @override
  void dispose() {
    contentBlocks.removeListener(_onBlockChanged);
    _authSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    if (!mounted) return;
    final uid = FirebaseService.verifiedUser?.uid;
    final epoch = ++_favoriteEpoch;
    // Clear immediately when account changes; never show the prior account's
    // favorites to a new account/guest, even while asynchronous loading runs.
    setState(() {
      _favoritesUid = uid;
      _favoritesReady = false;
      _favoriteSaving = false;
      _favRestaurants.clear();
      _favEvenings.clear();
    });
    Map<String, Set<String>>? loaded;
    try {
      loaded = uid == null
          ? await _guestFavoritesStore.load()
          : await FirebaseService.loadFavorites(uid);
    } catch (_) {
      loaded = null;
    }
    if (!mounted || epoch != _favoriteEpoch || FirebaseService.verifiedUser?.uid != uid) return;
    setState(() {
      _favRestaurants.addAll(loaded?['restaurants'] ?? <String>{});
      _favEvenings.addAll(loaded?['evenings'] ?? <String>{});
      _favoritesReady = loaded != null;
    });
  }

  Future<void> _toggleFavorite(String id, {required bool evening}) async {
    if (!_favoritesReady || _favoriteSaving) {
      if (!_favoritesReady && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('المفضلة غير متاحة حالياً. جرّب مرة ثانية.'),
        ));
        if (!_favoriteSaving) _loadFavorites();
      }
      return;
    }
    final uid = _favoritesUid;
    if (uid != FirebaseService.verifiedUser?.uid) {
      _loadFavorites();
      return;
    }
    final epoch = _favoriteEpoch;
    final ids = evening ? _favEvenings : _favRestaurants;
    final add = !ids.contains(id);
    final next = {...ids};
    if (add) { next.add(id); } else { next.remove(id); }
    setState(() => _favoriteSaving = true);
    bool saved;
    try {
      saved = uid == null
          ? await _guestFavoritesStore.save(next, evening: evening)
          : await FirebaseService.updateFavorite(uid, id, evening: evening, add: add);
    } catch (_) { saved = false; }
    if (!mounted || epoch != _favoriteEpoch || uid != FirebaseService.verifiedUser?.uid) return;
    setState(() {
      _favoriteSaving = false;
      if (saved) {
        ids..clear()..addAll(next);
      }
    });
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('تعذر حفظ المفضلة. جرّب مرة ثانية.'),
      ));
    }
  }

  void _toggleRestaurant(String id) { _toggleFavorite(id, evening: false); }
  void _toggleEvening(String id) { _toggleFavorite(id, evening: true); }

  void _openDiscovery(int section) => setState(() { _tab = 0; _discoverySection = section; });
  void _selectCity(String? city) => setState(() => _city = city);

  @override
  Widget build(BuildContext context) {
    // Depend explicitly on the inherited theme so const navigation children
    // rebuild when day/night switches, including global artwork colors.
    Theme.of(context);
    return FutureBuilder<void>(future: _restaurantLoad, builder: (context, snapshot) {
      final Widget discovery = switch (_discoverySection) {
        1 => DishesPage(favRestaurants: _favRestaurants, onToggleRestaurant: _toggleRestaurant,
          city: _city, onCityChanged: _selectCity, onBack: () => _openDiscovery(0)),
        2 => EveningsPage(favEvenings: _favEvenings, onToggleEvening: _toggleEvening, onBack: () => _openDiscovery(0)),
        _ => HomePage(
          onOpenRestaurants: () => _openDiscovery(1),
          onOpenEvenings: () => _openDiscovery(2),
          onOpenMap: () => setState(() => _tab = 1),
          onOpenOffers: () => setState(() => _tab = 2),
          city: _city, onCityChanged: _selectCity,
          favRestaurants: _favRestaurants, onToggleRestaurant: _toggleRestaurant,
          favEvenings: _favEvenings, onToggleEvening: _toggleEvening,
          loadingRestaurants: snapshot.connectionState != ConnectionState.done,
        ),
      };
      final pages = [
        discovery,
        MapPage(city: _city),
        OffersPage(favRestaurants: _favRestaurants, onToggleRestaurant: _toggleRestaurant),
        FavoritesPage(favRestaurants: _favRestaurants, favEvenings: _favEvenings,
          onToggleRestaurant: _toggleRestaurant, onToggleEvening: _toggleEvening),
        const AccountPage(),
      ];
      return Scaffold(
        body: SafeArea(child: pages[_tab]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() { _tab = i; if(i == 0) _discoverySection = 0; }),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'اكتشف'),
            NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'الخريطة'),
            NavigationDestination(icon: Icon(Icons.local_offer_outlined), selectedIcon: Icon(Icons.local_offer), label: 'العروض'),
            NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'المفضلة'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
          ],
        ),
      );
    });
  }
}

// ---------------------------------------------------------------------------
// عناصر مشتركة
// ---------------------------------------------------------------------------

class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: kLightGold,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kGold),
      ),
      child: Text('مثال للعرض',
          style: TextStyle(fontSize: 11, color: kDarkGold, fontWeight: FontWeight.w600)),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 120});
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Image.memory(
        base64Decode(logoBase64),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(Icons.restaurant_menu,
            size: size * 0.7, color: kDarkGold),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الصفحة الرئيسية
// ---------------------------------------------------------------------------

class CitySelector extends StatelessWidget {
  const CitySelector({super.key, required this.city, required this.onChanged});
  final String? city;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    isExpanded: true,
    initialValue: city ?? '',
    decoration: InputDecoration(labelText: 'المدينة', prefixIcon: Icon(Icons.location_city, color: kDarkGold)),
    items: [const DropdownMenuItem(value: '', child: Text('كل العراق')),
      for (final name in discoveryCities) DropdownMenuItem(value: name, child: Text(name))],
    onChanged: (value) => onChanged(value == null || value.isEmpty ? null : value),
  );
}

class _ResponsiveList extends StatelessWidget {
  const _ResponsiveList({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 1120),
    child: ListView(padding: const EdgeInsets.all(20), children: children),
  ));
}

class _EmptyDiscovery extends StatelessWidget {
  const _EmptyDiscovery({required this.title, required this.message, required this.icon,
    this.actionLabel, this.onAction});
  final IconData icon;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Card(
    color: kCard, elevation: 0,
    child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      Icon(icon, size: 34, color: kDarkGold), const SizedBox(height: 8),
      Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 6), Text(message, textAlign: TextAlign.center, style: TextStyle(color: kMuted, height: 1.5)),
      if (onAction != null && actionLabel != null) ...[
        const SizedBox(height: 12), OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    ])),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onOpenRestaurants,
    required this.onOpenEvenings,
    required this.onOpenMap,
    required this.onOpenOffers,
    required this.city,
    required this.onCityChanged,
    required this.favRestaurants,
    required this.onToggleRestaurant,
    required this.favEvenings,
    required this.onToggleEvening,
    required this.loadingRestaurants,
  });

  final VoidCallback onOpenRestaurants, onOpenEvenings, onOpenMap, onOpenOffers;
  final String? city;
  final ValueChanged<String?> onCityChanged;
  final Set<String> favRestaurants, favEvenings;
  final ValueChanged<String> onToggleRestaurant, onToggleEvening;
  final bool loadingRestaurants;

  @override
  Widget build(BuildContext context) {
    final nearby = visibleRestaurants.where((r) => _matchesRestaurant(r, '', city)).toList()..sort(_compareRestaurants);
    final hasLive = nearby.any((r) => !r.isDemo);
    final featured = nearby.where((r) => r.featured && !r.isDemo).take(2).toList();
    void browseFood() { dishQuery.value = ''; onOpenRestaurants(); }
    return _ResponsiveList(children: [
      Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8, runSpacing: 4, children: [
        Text(baghdadGreeting(),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk)),
        Row(mainAxisSize: MainAxisSize.min, children: [
          const ThemeToggle(),
          IconButton(icon: Icon(Icons.notifications_outlined, color: kDarkGold), tooltip: 'الإشعارات',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()))),
        ]),
      ]),
      const SizedBox(height: 16),
      Row(children: [
        const Logo(size: 72), const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('وين نروح؟', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: kInk)),
          Text('مطاعم وأماكن وأمسيات… بدون حيرة', style: TextStyle(color: kMuted, height: 1.4)),
        ])),
      ]),
      const SizedBox(height: 20),
      TextFormField(
        initialValue: dishQuery.value,
        decoration: InputDecoration(hintText: 'ابحث عن أكلة أو مطعم…', prefixIcon: Icon(Icons.search, color: kDarkGold), suffixIcon: IconButton(tooltip: 'بحث', icon: Icon(Icons.arrow_forward, color: kDarkGold), onPressed: onOpenRestaurants)),
        textInputAction: TextInputAction.search,
        onChanged: (value) => dishQuery.value = value.trim(),
        onFieldSubmitted: (value) { dishQuery.value = value.trim(); onOpenRestaurants(); },
      ),
      const SizedBox(height: 12),
      CitySelector(city: city, onChanged: onCityChanged),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () async {
          final ok = await requestUserLocation();
          if (!context.mounted) return;
          if (ok) onCityChanged(null);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok
              ? 'تم تحديد موقعك. راح نرتب الأماكن الفعلية حسب المسافة.'
              : 'الموقع غير متاح؛ تگدر تختار المدينة يدوياً.')));
          if (ok) browseFood();
        },
        icon: const Icon(Icons.my_location_outlined), label: const Text('حدد موقعي واعرض الأقرب إلي'),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _BigCard(icon: Icons.restaurant_menu, title: 'وين ناكل؟', subtitle: 'مطاعم وأكلات', onTap: browseFood)),
        const SizedBox(width: 10),
        Expanded(child: _BigCard(icon: Icons.nightlife_outlined, title: 'أمسيات', subtitle: 'فعاليات وطلعات', onTap: onOpenEvenings)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _BigCard(icon: Icons.account_balance_outlined, title: 'أماكن تاريخية', subtitle: 'استكشف العراق',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoricalPlacesPage())))),
        const SizedBox(width: 10),
        Expanded(child: _BigCard(icon: Icons.map_outlined, title: 'الخريطة', subtitle: 'اكتشف الأماكن', onTap: onOpenMap)),
      ]),
      const SizedBox(height: 24),
      Text('شنو تشتهي اليوم؟', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 820 ? 5 : (constraints.maxWidth >= 510 ? 4 : 3);
        return GridView.count(
          crossAxisCount: columns, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.15,
          children: [
            for (final (name, icon) in foodCategories)
              Semantics(button: true, label: name, child: InkWell(
                onTap: () { dishQuery.value = name; onOpenRestaurants(); },
                borderRadius: BorderRadius.circular(14),
                child: DecoratedBox(decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kDarkGold.withValues(alpha: 0.35))),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: kLightGold, shape: BoxShape.circle),
                      child: Icon(icon, color: kDarkGold, size: 30)),
                    const SizedBox(height: 6),
                    Flexible(child: Text(name, maxLines: 2, textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kInk))),
                  ])),
              )),
          ],
        );
      }),
      const SizedBox(height: 24),
      Row(children: [
        Expanded(child: Text(userLat != null && hasLive ? 'مطاعم قريبة منك' : 'مطاعم مقترحة',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
        TextButton(onPressed: browseFood, child: const Text('شوف الكل')),
      ]),
      if (loadingRestaurants) const LinearProgressIndicator(),
      if (nearby.any((r) => r.isDemo))
        Text('المطاعم الموسومة «مثال للعرض» بيانات تجريبية وليست مطاعم فعلية.', style: TextStyle(color: kMuted, fontSize: 13)),
      const SizedBox(height: 8),
      if (nearby.isEmpty) _EmptyDiscovery(icon: Icons.restaurant_outlined, title: 'ماكو مطاعم منشورة في هذا الاختيار',
        message: 'اختار مدينة أخرى أو اعرض كل العراق. المطاعم تظهر بعد موافقة الإدارة.',
        actionLabel: 'كل العراق', onAction: city == null ? null : () => onCityChanged(null)),
      for (final r in nearby.take(3))
        RestaurantCard(restaurant: r, isFavorite: favRestaurants.contains(r.id), onToggleFavorite: () => onToggleRestaurant(r.id)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: Text('العروض', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
        TextButton(onPressed: onOpenOffers, child: const Text('العروض كلها')),
      ]),
      if (featured.isEmpty) _EmptyDiscovery(icon: Icons.local_offer_outlined, title: 'العروض قريباً',
        message: 'العروض المنشورة راح تظهر هنا، بدون إعلانات وهمية.')
      else for (final r in featured) RestaurantCard(restaurant: r, isFavorite: favRestaurants.contains(r.id), onToggleFavorite: () => onToggleRestaurant(r.id)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: Text('طلعة الليلة — أمسيات', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
        TextButton(onPressed: onOpenEvenings, child: const Text('كل الأمسيات')),
      ]),
      for (final e in demoEvenings.take(2)) EveningCard(evening: e,
        isFavorite: favEvenings.contains(e.id), onToggleFavorite: () => onToggleEvening(e.id)),
    ]);
  }
}

class _BigCard extends StatelessWidget {
  const _BigCard({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    color: kCard, elevation: 0, clipBehavior: Clip.antiAlias, margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: kDarkGold.withValues(alpha: 0.45))),
    child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(children: [
        Icon(icon, size: 28, color: kDarkGold), const SizedBox(height: 6),
        Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk)),
        Text(subtitle, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: kMuted)),
      ]))),
  );
}

// ---------------------------------------------------------------------------
// المطاعم
// ---------------------------------------------------------------------------

class RestaurantsPage extends StatefulWidget {
  const RestaurantsPage({
    super.key,
    required this.favRestaurants,
    required this.onToggleRestaurant,
  });

  final Set<String> favRestaurants;
  final ValueChanged<String> onToggleRestaurant;

  @override
  State<RestaurantsPage> createState() => _RestaurantsPageState();
}

class _RestaurantsPageState extends State<RestaurantsPage> {
  String _query = dishQuery.value;
  final _searchController = TextEditingController(text: dishQuery.value);
  String _filter = 'الكل';
  static const _filters = ['الكل', 'عراقي', 'شرقي', 'كافيه', 'عائلي', 'توصيل'];

  @override
  void dispose() { _searchController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final results = ([...visibleRestaurants.where((r) => !r.isExpired)]..sort((a,b){ final f=(b.featured?1:0).compareTo(a.featured?1:0); if(f!=0) return f; final da=distanceKm(a)??1e9; final db=distanceKm(b)??1e9; return da.compareTo(db); })).where((r) {
      final matchesFilter = _filter == 'الكل' ||
          r.cuisine == _filter ||
          r.tags.contains(_filter);
      final q = _query.trim();
      return matchesFilter && matchesDishSearch(q, _restaurantSearchFields(r));
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('وين ناكل؟',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        Text('المطاعم الموسومة «مثال للعرض» بيانات تجريبية.',
            style: TextStyle(color: kMuted)),
        const SizedBox(height: 16),
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'ابحث هنا…',
            prefixIcon: Icon(Icons.search, color: kDarkGold),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final f in _filters)
              ChoiceChip(
                label: Text(f,
                    style: TextStyle(
                        color: _filter == f ? Colors.black : kInk,
                        fontWeight: _filter == f ? FontWeight.bold : FontWeight.normal)),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (results.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('ما لقينا نتيجة… جرّب كلمة ثانية')),
          ),
        for (final r in results)
          RestaurantCard(
            restaurant: r,
            isFavorite: widget.favRestaurants.contains(r.id),
            onToggleFavorite: () => widget.onToggleRestaurant(r.id),
          ),
      ],
    );
  }
}

class RestaurantCard extends StatefulWidget {
  const RestaurantCard({super.key, required this.restaurant, required this.isFavorite, required this.onToggleFavorite});
  final Restaurant restaurant;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  @override
  State<RestaurantCard> createState() => _RestaurantCardState();
}

class _RestaurantCardState extends State<RestaurantCard> {
  late Future<double> _rating = _loadRating();
  Future<double> _loadRating() => widget.restaurant.isDemo
      ? Future.value(0) : FirebaseServiceMore.averageRating(widget.restaurant.id);
  @override
  void didUpdateWidget(covariant RestaurantCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurant.id != widget.restaurant.id) _rating = _loadRating();
  }
  void _openDetails() => Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantDetailPage(
    restaurant: widget.restaurant, isFavorite: widget.isFavorite, onToggleFavorite: widget.onToggleFavorite,
  )));
  @override
  Widget build(BuildContext context) {
    final r = widget.restaurant;
    final distance = distanceKm(r);
    final open = restaurantOpenStatus(r);
    final artwork = Container(height: 126, color: kLightGold, alignment: Alignment.center,
      child: Icon(Icons.restaurant_menu, color: kDarkGold, size: 40));
    final thumbnail = r.photoUrl != null && !r.isDemo ? Image.network(r.photoUrl!, height: 126, width: double.infinity,
      fit: BoxFit.cover, frameBuilder: (context, child, frame, sync) => sync || frame != null ? child : artwork,
      errorBuilder: (_, __, ___) => artwork) : artwork;
    return Card(
      color: kCard, elevation: 0, clipBehavior: Clip.antiAlias, margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: kDarkGold.withValues(alpha: 0.4))),
      child: InkWell(onTap: _openDetails, child: LayoutBuilder(builder: (context, constraints) {
        final body = Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(r.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: kInk))),
            IconButton(tooltip: widget.isFavorite ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
              icon: Icon(widget.isFavorite ? Icons.favorite : Icons.favorite_border, color: kDarkGold), onPressed: widget.onToggleFavorite),
          ]),
          if (r.isDemo) const DemoBadge()
          else if (r.featured) Text('★ إعلان مميز', style: TextStyle(fontSize: 12, color: kDarkGold, fontWeight: FontWeight.w600)),
          Text('${r.cuisine} • ${r.area.isNotEmpty ? r.area : 'العنوان غير محدد'}', style: TextStyle(color: kMuted, height: 1.4)),
          const SizedBox(height: 8),
          Wrap(spacing: 12, runSpacing: 8, children: [
            _RestaurantMeta(Icons.payments_outlined, r.priceLevel == '—' ? 'السعر غير محدد' : 'الأسعار: ${r.priceLevel}'),
            if (distance != null) _RestaurantMeta(Icons.place_outlined, '${distance.toStringAsFixed(1)} كم'),
            if (open != null) _RestaurantMeta(Icons.schedule_outlined, open ? 'مفتوح حسب الدوام' : 'مغلق حسب الدوام')
            else if (!r.isDemo) const _RestaurantMeta(Icons.schedule_outlined, 'الدوام غير مؤكد'),
            if (r.hasDelivery) const _RestaurantMeta(Icons.delivery_dining_outlined, 'بيه توصيل'),
            if (r.hasEvenings) const _RestaurantMeta(Icons.nightlife_outlined, 'أمسيات'),
            if (!r.isDemo) FutureBuilder<double>(future: _rating, builder: (context, snap) => _RestaurantMeta(
              Icons.star_border, (snap.data ?? 0) > 0 ? '${snap.data!.toStringAsFixed(1)} / 5' : 'لا تقييم بعد')),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 8, children: [
            TextButton.icon(onPressed: _openDetails, icon: const Icon(Icons.restaurant_menu_outlined, size: 18), label: const Text('التفاصيل والمنيو')),
            if (!r.isDemo && r.lat != null && r.lng != null)
              TextButton.icon(onPressed: () => showDirectionsChooser(context, r.lat!, r.lng!, r.name),
                icon: const Icon(Icons.directions_outlined, size: 18), label: const Text('الاتجاهات')),
          ]),
        ]));
        if (constraints.maxWidth >= 630) {
          return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            SizedBox(width: 190, child: thumbnail), Expanded(child: body),
          ]);
        }
        return Column(children: [thumbnail, body]);
      })),
    );
  }
}

class _RestaurantMeta extends StatelessWidget {
  const _RestaurantMeta(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 16, color: kDarkGold), const SizedBox(width: 4), Text(label, style: TextStyle(color: kInk, fontSize: 12)),
  ]);
}

String? _whatsappNumber(String phone) {
  final digits = asciiTimeDigits(phone).replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('07') && digits.length == 11) return '964${digits.substring(1)}';
  if (digits.startsWith('9647') && digits.length == 13) return digits;
  if (digits.startsWith('009647') && digits.length == 15) return digits.substring(2);
  return null;
}

class RestaurantDetailPage extends StatefulWidget {
  const RestaurantDetailPage({
    super.key,
    required this.restaurant,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  final Restaurant restaurant;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  @override
  State<RestaurantDetailPage> createState() => _RestaurantDetailPageState();
}

class _RestaurantDetailPageState extends State<RestaurantDetailPage> {
  late bool _isFavorite = widget.isFavorite;
  bool _liked = false;
  int _likeCount = 0;
  final List<WainComment> _comments = [];
  bool _publishingComment = false;
  final _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (!widget.restaurant.isDemo) _loadSocial();
  }

  Future<void> _loadSocial() async {
    final comments = await FirebaseServiceExtras.loadComments(widget.restaurant.id);
    final count = await FirebaseServiceExtras.likeCount(widget.restaurant.id);
    if (!mounted) return;
    setState(() { _comments..clear()..addAll(comments); _likeCount = count; });
  }

  @override
  void dispose() { _commentController.dispose(); super.dispose(); }

  Future<void> _report(String subject) async {
    final accepted = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('إرسال بلاغ للإدارة'),
      content: const Text('سيتم مراجعة المحتوى المبلّغ عنه من قبل الإدارة.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إرسال البلاغ')),
      ],
    ));
    if (accepted != true || !mounted) return;
    if (FirebaseService.verifiedUser == null) {
      final opened = await openSupportEmail('بلاغ وين نروح', subject);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(opened
        ? 'أرسل الرسالة من تطبيق البريد لإكمال البلاغ.'
        : 'سجّل الدخول للإبلاغ من التطبيق أو راسل $supportEmail.')));
      return;
    }
    final ok = await FirebaseService.reportContent(subject);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'وصل البلاغ للإدارة' : 'تعذر إرسال البلاغ، حاول مرة ثانية')));
  }

  Future<void> _block(String uid, {bool leavePage = false}) async {
    if (uid.isEmpty || uid == FirebaseService.currentUser?.uid) return;
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('حظر هذا المستخدم'),
      content: const Text('راح تختفي منشوراته وتعليقاته من هذا الجهاز. تقدر تلغي الحظر من حسابي.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حظر')),
      ],
    ));
    if (confirmed != true || !mounted) return;
    try {
      await contentBlocks.block(uid);
      if (!mounted) return;
      if (leavePage) Navigator.pop(context);
      else setState(() {});
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ الحظر')));
    }
  }

  void _toggle() {
    setState(() => _isFavorite = !_isFavorite);
    widget.onToggleFavorite();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.restaurant;
    return Scaffold(
      appBar: AppBar(title: Text(r.name)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (!r.isDemo && r.photoUrl != null)
            ClipRRect(borderRadius: BorderRadius.circular(20),
                child: Image.network(r.photoUrl!, height: 220, width: double.infinity, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Center(child: Logo(size: 110))))
          else
            const Center(child: Logo(size: 110)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(r.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.bold)),
              ),
              if (r.isDemo) ...[const SizedBox(width: 8), const DemoBadge()],
            ],
          ),
          if (!r.isDemo && r.galleryUrls.isNotEmpty) ...[
            const SizedBox(height: 16),
            _PhotoCarousel(urls: r.galleryUrls.take(10).toList()),
          ],
          const SizedBox(height: 16),
          const Align(alignment: AlignmentDirectional.centerStart,
              child: Text('وصف المطعم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          const SizedBox(height: 6),
          Align(alignment: AlignmentDirectional.centerStart,
              child: Text(r.description, style: const TextStyle(height: 1.7))),
          const SizedBox(height: 20),
          _InfoRow(Icons.restaurant_menu, 'نوع الأكل', r.cuisine),
          _InfoRow(Icons.place_outlined, 'الموقع', r.area),
          if (distanceKm(r) != null)
            _InfoRow(Icons.my_location_outlined, 'يبعد عنك', '${distanceKm(r)!.toStringAsFixed(1)} كم'),
          _InfoRow(Icons.delivery_dining_outlined, 'التوصيل',
              r.hasDelivery ? 'متوفر' : 'غير متوفر'),
          _InfoRow(Icons.nightlife_outlined, 'أمسيات في المطعم',
              r.hasEvenings ? 'توجد أمسيات' : 'لا توجد أمسيات'),
          _InfoRow(Icons.family_restroom_outlined, 'عائلي',
              r.familyFriendly ? 'مناسب للعائلات' : 'قعدة هادئة'),
          _InfoRow(Icons.schedule_outlined, 'أوقات الدوام', r.hours),
          _InfoRow(Icons.payments_outlined, 'الأسعار', r.priceLevel),
          _InfoRow(Icons.groups_outlined, 'مناسب للمجموعات', r.groupsFriendly ? 'نعم' : 'لا'),
          _InfoRow(Icons.local_parking_outlined, 'مواقف سيارات', r.hasParking ? 'متوفرة' : 'غير متوفرة'),
          _InfoRow(Icons.child_friendly_outlined, 'مناسب للأطفال', r.kidsFriendly ? 'نعم' : 'لا'),
          _InfoRow(Icons.deck_outlined, 'جلسات خارجية', r.outdoorSeating ? 'حديقة / تراس' : 'داخلية'),
          _InfoRow(Icons.event_seat_outlined, 'حجز طاولة', r.hasBooking ? 'متوفر' : 'غير متوفر'),
          if (!r.isDemo && r.phone.isNotEmpty) _InfoRow(Icons.phone_outlined, 'التواصل', r.phone),
          const SizedBox(height: 20),
          const Text('قائمة الأكل',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final item in r.menu)
            Card(
              child: ListTile(
                leading: !r.isDemo && item.photoUrl != null
                    ? ClipRRect(borderRadius: BorderRadius.circular(10),
                        child: Image.network(item.photoUrl!, width: 56, height: 56, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(Icons.restaurant_menu, color: kDarkGold)))
                    : CircleAvatar(backgroundColor: kLightGold,
                        child: Icon(Icons.restaurant_menu, color: kDarkGold)),
                title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: item.description.isEmpty ? null : Text(item.description),
                trailing: Text(item.price,
                    style: TextStyle(color: kDarkGold, fontWeight: FontWeight.bold)),
              ),
            ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: kGold,
                      foregroundColor: Colors.black),
                  onPressed: r.isDemo || r.phone.isEmpty ? null : () => launchUrl(Uri(scheme: 'tel', path: asciiTimeDigits(r.phone).replaceAll(RegExp(r'[^0-9+]'), ''))),
                  icon: const Icon(Icons.phone_outlined),
                  label: const Text('اتصال / حجز'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: kDarkGold,
                    side: BorderSide(color: kGold)),
                onPressed: _toggle,
                icon: Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border),
                label: const Text('المفضلة'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!r.isDemo) _RatingStars(restaurantId: r.id),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            if (!r.isDemo && r.lat != null && r.lng != null)
              OutlinedButton.icon(
                onPressed: () => showDirectionsChooser(context, r.lat!, r.lng!, r.name),
                icon: const Icon(Icons.directions_outlined),
                label: const Text('الاتجاهات'),
                style: OutlinedButton.styleFrom(foregroundColor: kDarkGold, side: BorderSide(color: kGold)),
              ),
            if (!r.isDemo && _whatsappNumber(r.phone) != null) OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.parse(
                  'https://wa.me/${_whatsappNumber(r.phone)}'),
                  mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('واتساب'),
              style: OutlinedButton.styleFrom(foregroundColor: kDarkGold, side: BorderSide(color: kGold)),
            ),
          ]),
          if (!r.isDemo) ...[
          Wrap(spacing: 8, children: [
            TextButton.icon(onPressed: () => _report('بلاغ عن مطعم: ${r.name} (restaurantId: ${r.id})'),
              icon: const Icon(Icons.flag_outlined), label: const Text('الإبلاغ عن المطعم')),
            if (r.ownerUid != null) TextButton(onPressed: () => _report('بلاغ عن صاحب مطعم: ${r.name} (uid: ${r.ownerUid}, restaurantId: ${r.id})'), child: const Text('الإبلاغ عن الناشر')),
            if (r.ownerUid != null && r.ownerUid != FirebaseService.currentUser?.uid)
              TextButton(onPressed: () => _block(r.ownerUid!, leavePage: true), child: const Text('حظر الناشر')),
          ]),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: kDarkGold,
                    side: BorderSide(color: kGold)),
                onPressed: () async {
                  if (FirebaseService.verifiedUser == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('سجّل دخول برقم الموبايل حتى تسوي لايك')));
                    return;
                  }
                  setState(() { _liked = !_liked; _likeCount += _liked ? 1 : -1; });
                  await FirebaseServiceExtras.toggleLike(r.id, _liked);
                },
                icon: Icon(_liked ? Icons.thumb_up : Icons.thumb_up_outlined),
                label: Text('لايك ($_likeCount)'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text('التعليقات',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (!_comments.any((c) => !contentBlocks.blocks(c.uid)))
            const Text('بعد ماكو تعليقات، كن أول من يعلّق.'),
          for (final c in _comments.where((c) => !contentBlocks.blocks(c.uid)))
            Card(child: ListTile(
              leading: Icon(Icons.person_outline, color: kDarkGold),
              title: Text(c.text),
              trailing: PopupMenuButton<String>(
                tooltip: 'خيارات التعليق',
                onSelected: (action) {
                  if (action == 'block') { _block(c.uid); }
                  else if (action == 'user') { _report('بلاغ عن مستخدم (uid: ${c.uid}, restaurantId: ${r.id}, commentId: ${c.id})'); }
                  else { _report('بلاغ عن تعليق (restaurantId: ${r.id}, commentId: ${c.id})'); }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'comment', child: Text('الإبلاغ عن التعليق')),
                  if (c.uid.isNotEmpty) const PopupMenuItem(value: 'user', child: Text('الإبلاغ عن المستخدم')),
                  if (c.uid.isNotEmpty && c.uid != FirebaseService.currentUser?.uid)
                    const PopupMenuItem(value: 'block', child: Text('حظر المستخدم')),
                ],
              ),
            )),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: const InputDecoration(
                    hintText: 'اكتب تعليقك…',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: kGold, foregroundColor: Colors.black),
                onPressed: _publishingComment ? null : () async {
                  final text = _commentController.text.trim();
                  if (text.isEmpty) return;
                  if (FirebaseService.verifiedUser == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('سجّل دخول برقم الموبايل حتى تعلّق')));
                    return;
                  }
                  if (text.length > 500) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('التعليق طويل، الحد 500 حرف.'))); return; }
                  if (!await confirmContentRules(context) || !mounted || _publishingComment) return;
                  setState(() => _publishingComment = true);
                  final ok = await FirebaseServiceExtras.addComment(r.id, text);
                  if (!mounted) return;
                  setState(() => _publishingComment = false);
                  if (ok) {
                    _commentController.clear();
                    await _loadSocial();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('ما انحفظ التعليق، حاول مرة ثانية')));
                  }
                },
                icon: const Icon(Icons.send_outlined),
                label: const Text('نشر'),
              ),
            ],
          ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: kDarkGold),
          const SizedBox(width: 10),
          Text('$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الأمسيات
// ---------------------------------------------------------------------------

class EveningsPage extends StatelessWidget {
  const EveningsPage({
    super.key,
    required this.favEvenings,
    required this.onToggleEvening,
    this.onBack,
  });

  final Set<String> favEvenings;
  final ValueChanged<String> onToggleEvening;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return _ResponsiveList(children: [
        if (onBack != null) Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: onBack, icon: const Icon(Icons.arrow_back), label: const Text('رجوع للاكتشاف'))),
        const Text('أمسيات وفعاليات',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        Text('كل الأمسيات المعروضة حاليًا أمثلة للعرض فقط.',
            style: TextStyle(color: kMuted)),
        const SizedBox(height: 16),
        for (final e in demoEvenings)
          EveningCard(
            evening: e,
            isFavorite: favEvenings.contains(e.id),
            onToggleFavorite: () => onToggleEvening(e.id),
          ),
      ],
    );
  }
}

class EveningCard extends StatelessWidget {
  const EveningCard({
    super.key,
    required this.evening,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  final Evening evening;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final e = evening;
    return Card(
      color: kCard,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF6B5A24)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('${e.place} • ${e.dateLabel} • ${e.timeLabel}', style: TextStyle(color: kDarkGold)),
                const SizedBox(height: 10),
                Text(e.description, style: const TextStyle(height: 1.7)),
              ]),
            ),
          ),
        ),
        leading: CircleAvatar(
                backgroundColor: kLightGold,
                child: Icon(Icons.nightlife, color: kDarkGold),
              ),
        title: Row(
          children: [
            Expanded(
              child: Text(e.title,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: kInk)),
            ),
            const DemoBadge(),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${e.place} • ${e.type}\n${e.dateLabel} • ${e.timeLabel}\n${e.description}',
            style: TextStyle(color: kMuted, height: 1.5),
          ),
        ),
        trailing: IconButton(
          icon: Icon(
            isFavorite ? Icons.bookmark : Icons.bookmark_border,
            color: kDarkGold,
          ),
          onPressed: onToggleFavorite,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// المفضلة
// ---------------------------------------------------------------------------

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({
    super.key,
    required this.favRestaurants,
    required this.favEvenings,
    required this.onToggleRestaurant,
    required this.onToggleEvening,
  });

  final Set<String> favRestaurants;
  final Set<String> favEvenings;
  final ValueChanged<String> onToggleRestaurant;
  final ValueChanged<String> onToggleEvening;

  @override
  Widget build(BuildContext context) {
    final restaurants =
        visibleRestaurants.where((r) => favRestaurants.contains(r.id)).toList();
    final evenings =
        demoEvenings.where((e) => favEvenings.contains(e.id)).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('المفضلة',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        Text(FirebaseService.verifiedUser == null
            ? 'مفضلة الضيف محفوظة على هذا الجهاز.'
            : 'مفضلة الحساب محفوظة في حسابك.',
            style: TextStyle(color: kMuted)),
        const SizedBox(height: 16),
        if (restaurants.isEmpty && evenings.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
                child: Text('بعد ما ضفت شي للمفضلة… اختار قلب أو علامة حفظ')),
          ),
        for (final r in restaurants)
          RestaurantCard(
            restaurant: r,
            isFavorite: true,
            onToggleFavorite: () => onToggleRestaurant(r.id),
          ),
        for (final e in evenings)
          EveningCard(
            evening: e,
            isFavorite: true,
            onToggleFavorite: () => onToggleEvening(e.id),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// الحساب: تصفح كضيف + تسجيل اختياري برقم الموبايل
// ---------------------------------------------------------------------------

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  String? _signedInPhone;
  String? _error;
  String _accountType = 'زائر';
  bool _busy = false;
  PhoneCodeSession? _phoneSession;
  String? _pendingPhone;
  StreamSubscription<User?>? _accountAuth;

  @override
  void initState() {
    super.initState();
    _accountAuth = FirebaseService.authChanges.listen((_) {
      if (!_busy && _phoneSession == null) _restoreAccount();
    });
    _restoreAccount();
  }

  @override
  void dispose() {
    _accountAuth?.cancel();
    _phoneController.dispose();
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  String get _normalizedPhone {
    var phone = _phoneController.text.replaceAll(RegExp(r'[^0-9+]'), '');
    if (phone.startsWith('+964')) phone = '0${phone.substring(4)}';
    if (phone.startsWith('964')) phone = '0${phone.substring(3)}';
    return phone;
  }

  String get _requestedRole => _accountType == 'صاحب مطعم' ? 'owner' : 'visitor';

  void _applyRole(String role, String phone) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = null;
      _signedInPhone = phone;
      _phoneSession = null;
      _pendingPhone = null;
      _codeController.clear();
      _accountType = role == 'admin' ? 'الإدارة' : role == 'owner' ? 'صاحب مطعم' : 'زائر';
    });
  }

  void _finishError(String message) {
    if (!mounted) return;
    setState(() { _busy = false; _error = message; });
  }

  Future<void> _restoreAccount() async {
    if (!mounted) return;
    final user = FirebaseService.currentUser;
    if (user == null || user.isAnonymous) {
      setState(() {
        _signedInPhone = null;
        _accountType = 'زائر';
        _busy = false;
        _error = null;
      });
      return;
    }
    setState(() => _busy = true);
    // Google administrators may have no phone or user profile.
    if (await FirebaseService.isVerifiedAdmin()) {
      if (!mounted) return;
      if (FirebaseService.currentUser?.uid != user.uid) {
        await _restoreAccount();
        return;
      }
      _applyRole('admin', user.email ?? '');
      return;
    }
    final phoneUser = FirebaseService.verifiedUser;
    final role = await FirebaseService.readVerifiedRole();
    if (!mounted) return;
    if (FirebaseService.currentUser?.uid != user.uid) {
      await _restoreAccount();
      return;
    }
    if (role != null && phoneUser?.uid == user.uid) {
      _applyRole(role, phoneUser!.phoneNumber!);
    } else {
      setState(() {
        _signedInPhone = null;
        _accountType = 'زائر';
        _phoneController.text = user.phoneNumber ?? '';
      });
      _finishError('تعذر استعادة ملف الحساب. أعد المحاولة عند توفر الاتصال.');
    }
  }

  Future<void> _finishVerifiedProfile(String expectedPhone) async {
    final user = FirebaseService.verifiedUser;
    if (user == null || user.phoneNumber != expectedPhone) {
      _finishError('تعذر التحقق من رقم الموبايل.');
      return;
    }
    final role = await FirebaseService.ensureVerifiedUserProfile(
      _nameController.text.trim(), _requestedRole,
    );
    if (!mounted) return;
    if (role == null || FirebaseService.verifiedUser?.uid != user.uid) {
      setState(() { _phoneSession = null; _pendingPhone = null; });
      _finishError('تعذر حفظ ملف الحساب. أعد المحاولة عند توفر الاتصال.');
      return;
    }
    _applyRole(role, expectedPhone);
  }

  Future<void> _sendCode() async {
    final phone = _normalizedPhone;
    if (_nameController.text.trim().isEmpty) {
      _finishError('دخّل الاسم');
      return;
    }
    if (!RegExp(r'^07[0-9]{9}$').hasMatch(phone)) {
      _finishError('دخّل رقم موبايل عراقي صحيح يبدي بـ 07');
      return;
    }
    final e164 = '+964${phone.substring(1)}';
    setState(() { _busy = true; _error = null; });
    if (FirebaseService.verifiedUser?.phoneNumber == e164) {
      await _finishVerifiedProfile(e164);
      return;
    }
    try {
      final session = await FirebaseService.requestPhoneCode(e164);
      if (!mounted) return;
      setState(() {
        _pendingPhone = e164;
        _phoneSession = session;
        _codeController.clear();
        _busy = false;
      });
    } catch (_) {
      _finishError('تعذر إرسال رمز التحقق. تأكد من الاتصال أو جرّب لاحقاً؛ تگدر تستمر كضيف.');
    }
  }

  Future<void> _verifyCode() async {
    final session = _phoneSession;
    final phone = _pendingPhone;
    if (session == null || phone == null) return;
    final code = _codeController.text.trim();
    if (session.requiresCode && !RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      _finishError('دخّل رمز التحقق المكوّن من 6 أرقام');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await session.confirm(code);
      if (!mounted) return;
      await _finishVerifiedProfile(phone);
    } catch (_) {
      _finishError('لم يكتمل التحقق. تأكد من الرمز أو اطلب رمزاً جديداً.');
    }
  }

  Future<void> _requestDeletion() async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('طلب حذف الحساب والبيانات'),
      content: const Text('سيصل طلب حذف حسابك وبياناتك المرتبطة به إلى الإدارة للتحقق والتنفيذ. الحذف النهائي غير قابل للتراجع. إرسال الطلب لا يعني أن الحساب حُذف بعد.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('تأكيد طلب الحذف')),
      ],
    ));
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final ok = await FirebaseService.requestAccountDeletion();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok
      ? 'طلب الحذف عند الإدارة؛ تقدر تتابع الرد من مراسلة الإدارة.'
      : 'تعذر إرسال طلب الحذف. راسل $supportEmail أو حاول مرة ثانية.')));
  }

  Future<void> _signOut() async {
    setState(() { _busy = true; _error = null; });
    final ok = await FirebaseServiceExtras.signOut();
    if (!mounted) return;
    if (!ok) {
      _finishError('تعذر تسجيل الخروج. جرّب مرة ثانية.');
      return;
    }
    setState(() {
      _signedInPhone = null;
      _busy = false;
      _accountType = 'زائر';
      _phoneSession = null;
      _pendingPhone = null;
      _phoneController.clear();
      _codeController.clear();
      _nameController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(child: Logo(size: 96)),
        const SizedBox(height: 16),
        Text(
          _signedInPhone == null ? 'أهلاً بيك كضيف' : 'أهلاً بيك',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          _signedInPhone == null
              ? 'تكدر تتصفح المطاعم والأمسيات بدون حساب. التسجيل بسيط واختياري حتى تحفظ مفضلتك وتوصلك العروض.'
              : _accountType == 'الإدارة' ? 'مسجل دخول بحساب Google الموثّق' : 'مسجل دخول برقم $_signedInPhone',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
        const SizedBox(height: 24),
        if (_signedInPhone != null) ...[
          Card(
            child: ListTile(
              leading: Icon(Icons.verified_outlined, color: kDarkGold),
              title: const Text('حسابك مفعّل'),
              subtitle: Text(_accountType == 'الإدارة' ? 'صلاحية إدارة مؤكدة من الخادم.' : 'المفضلة والعروض مرتبطة بحسابك.'),
            ),
          ),
          const SizedBox(height: 16),
          Text('نوع الحساب: $_accountType', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          if (_accountType == 'صاحب مطعم') ...[
            Card(
              color: kLightGold,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  nativeAndroid ? 'إضافة المطاعم مجاناً خلال مرحلة الاختبار؛ الخدمات المدفوعة غير متاحة حالياً.' : 'النشر مجاني أول ${subscriptionSettings.freeMonths} أشهر، وبعدها اشتراك: ${subscriptionSettings.price}.\n${subscriptionSettings.paymentNote}',
                  style: const TextStyle(height: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SubmitRestaurantPage(ownerPhone: _signedInPhone!))),
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('إضافة / نشر مطعمي'),
              style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
            const SizedBox(height: 10),
            if (!nativeAndroid) OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RequestAdPage(ownerPhone: _signedInPhone!))),
              icon: const Icon(Icons.star_outline),
              label: const Text('طلب إعلان مميز / مدفوع'),
            ),
            const SizedBox(height: 10),
          ],
          if (_accountType != 'الإدارة') OutlinedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MessageAdminPage(from: _accountType, phone: _signedInPhone!))),
            icon: const Icon(Icons.mail_outline),
            label: Text(nativeAndroid ? 'مراسلة الإدارة' : 'مراسلة الإدارة / الدفع'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _signOut,
            icon: const Icon(Icons.logout),
            label: const Text('تسجيل الخروج'),
          ),
        ] else ...[
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'زائر', label: Text('زائر'), icon: Icon(Icons.person_outline)),
              ButtonSegment(value: 'صاحب مطعم', label: Text('عندي مطعم'), icon: Icon(Icons.storefront_outlined)),
            ],
            selected: {_accountType},
            onSelectionChanged: _busy || _phoneSession != null ? null : (v) => setState(() => _accountType = v.first),
          ),
          if (_accountType == 'صاحب مطعم') ...[
            const SizedBox(height: 10),
            Text('بعد التسجيل راح تظهر لك أدوات صاحب المطعم: نشر مطعمك وصوره وقائمة الأكل وطلب إعلان مميز، ويننشر بعد مراجعة الأدمن.',
                style: TextStyle(color: kMuted, height: 1.5)),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            enabled: !_busy && _phoneSession == null,
            decoration: const InputDecoration(
              labelText: 'الاسم',
              hintText: 'اسمك الكريم',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _phoneController,
            enabled: !_busy && _phoneSession == null,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'رقم الموبايل',
              hintText: '07xxxxxxxxx',
              prefixIcon: Icon(Icons.phone_android_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          if (_phoneSession?.requiresCode == true) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _codeController,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(labelText: 'رمز التحقق SMS', border: OutlineInputBorder()),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _busy ? null : _phoneSession == null ? _sendCode : _verifyCode,
            icon: const Icon(Icons.how_to_reg_outlined),
            label: Text(_busy ? 'جاري التحقق…' : _phoneSession == null ? 'إرسال رمز التحقق' : 'تأكيد الدخول'),
            style: FilledButton.styleFrom(
              backgroundColor: kGold,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
          if (_phoneSession != null)
            TextButton(
              onPressed: _busy ? null : () => setState(() { _phoneSession = null; _pendingPhone = null; _error = null; }),
              child: const Text('تغيير الرقم / طلب رمز جديد'),
            ),
          const SizedBox(height: 12),
          const Text(
            'ما راح نطلب تسجيل حتى تتصفح. الحساب بس للمفضلة والتقييم والعروض.',
            textAlign: TextAlign.center,
          ),
        ],
        if (_signedInPhone == null && FirebaseService.currentUser?.isAnonymous == false)
          TextButton(onPressed: _busy ? null : _signOut, child: const Text('تسجيل الخروج من الحساب الحالي')),
        if (_error != null) Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
        const SizedBox(height: 28),
        const Divider(),
        TextButton.icon(onPressed: () async {
          final ok = await launchUrl(Uri.parse(privacyUrl), mode: LaunchMode.externalApplication);
          if (!ok && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح السياسة')));
        }, icon: const Icon(Icons.privacy_tip_outlined), label: const Text('سياسة الخصوصية')),
        if (FirebaseService.verifiedUser != null) TextButton.icon(
          onPressed: _busy ? null : _requestDeletion,
          icon: const Icon(Icons.delete_outline), label: const Text('طلب حذف الحساب والبيانات')),
        if (contentBlocks.count > 0) TextButton.icon(
          onPressed: () async {
            try { await contentBlocks.clear(); if (mounted) setState(() {}); }
            catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إلغاء الحظر'))); }
          }, icon: const Icon(Icons.block_outlined), label: const Text('إلغاء حظر المستخدمين على هذا الجهاز')),

        TextButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage())),
          icon: const Icon(Icons.notifications_outlined),
          label: const Text('الإشعارات والعروض القريبة'),
        ),
        TextButton.icon(
          onPressed: _busy ? null : () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminLoginPage()));
            if (mounted) await _restoreAccount();
          },
          icon: const Icon(Icons.admin_panel_settings_outlined),
          label: const Text('دخول الإدارة (الأدمن)'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// مراسلة الإدارة، نشر مطعم، طلب إعلان مميز، ولوحة الأدمن
// ---------------------------------------------------------------------------

InputDecoration _field(String label, {String? hint}) => InputDecoration(
      labelText: label, hintText: hint, border: const OutlineInputBorder());

void _done(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  Navigator.pop(context);
}

class MessageAdminPage extends StatefulWidget {
  const MessageAdminPage({super.key, required this.from, required this.phone});
  final String from; final String phone;
  @override State<MessageAdminPage> createState() => _MessageAdminPageState();
}

class _MessageAdminPageState extends State<MessageAdminPage> {
  bool _sending = false;
  final _text = TextEditingController();
  List<Map<String, dynamic>> _mine = [];
  bool _loadingMine = true;

  @override
  void initState() {
    super.initState();
    _loadMine();
  }

  Future<void> _loadMine() async {
    final rows = await FirebaseServiceMessages.loadMyAdminMessages();
    if (mounted) setState(() { _mine = rows; _loadingMine = false; });
  }

  @override void dispose() { _text.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مراسلة الإدارة')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          if (!nativeAndroid) Text('للدفع والاشتراك: ${subscriptionSettings.paymentNote}',
              style: const TextStyle(height: 1.6)),
          if (!nativeAndroid && subscriptionSettings.facebookUrl.isNotEmpty)
            Text('فيسبوك: ${subscriptionSettings.facebookUrl}'),
          if (!nativeAndroid && subscriptionSettings.instagramUrl.isNotEmpty)
            Text('إنستغرام: ${subscriptionSettings.instagramUrl}'),
          const SizedBox(height: 16),
          TextField(controller: _text, maxLines: 5,
              decoration: _field('رسالتك للإدارة')),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _sending ? null : () async {
              final message = _text.text.trim();
              if (message.isEmpty) return;
              setState(() => _sending = true);
              final saved = await FirebaseService.sendAdminMessage(widget.from, widget.phone, message);
              if (!mounted) return;
              setState(() => _sending = false);
              if (!saved) {
                ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('تعذر إرسال الرسالة. تأكد من تسجيل الدخول والاتصال وحاول مرة ثانية.')));
                return;
              }
              _text.clear();
              ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('وصلت رسالتك للإدارة، والرد يظهر هنا')));
              await _loadMine();
            },
            icon: const Icon(Icons.send_outlined),
            label: const Text('إرسال'),
            style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
          const SizedBox(height: 28),
          const Text('رسائلك وردود الإدارة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_loadingMine)
            const Center(child: CircularProgressIndicator())
          else if (_mine.isEmpty)
            const Text('بعد ما مراسل الإدارة. أي رد من الإدارة راح يظهر هنا.')
          else
            for (final m in _mine)
              Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.mail_outline, color: kDarkGold, size: 18),
                    const SizedBox(width: 6),
                    const Text('رسالتك', style: TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 4),
                  Text('${m['text'] ?? ''}'),
                  const SizedBox(height: 10),
                  if ((m['replyText'] as String?)?.trim().isNotEmpty ?? false) ...[
                    Row(children: [
                      Icon(Icons.reply, color: kDarkGold, size: 18),
                      const SizedBox(width: 6),
                      const Text('رد الإدارة', style: TextStyle(fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 4),
                    Text('${m['replyText']}'),
                  ] else
                    Text('بانتظار رد الإدارة…', style: TextStyle(color: kMuted)),
                ]),
              )),
        ]),
      );
}

class SubmitRestaurantPage extends StatefulWidget {
  const SubmitRestaurantPage({super.key, required this.ownerPhone});
  final String ownerPhone;
  @override State<SubmitRestaurantPage> createState() => _SubmitRestaurantPageState();
}

class _SubmitRestaurantPageState extends State<SubmitRestaurantPage> {
  final _name = TextEditingController(), _cuisine = TextEditingController(),
      _area = TextEditingController(), _desc = TextEditingController(),
      _hours = TextEditingController(), _phone = TextEditingController();
  bool _delivery = false, _family = false, _evenings = false;
  bool _groups = false, _parking = false, _kids = false, _outdoor = false, _booking = false;
  String? _photoUrl;
  final _galleryLinks = TextEditingController();
  final _dishName = TextEditingController(), _dishDesc = TextEditingController(),
      _dishPrice = TextEditingController(), _dishPhoto = TextEditingController();
  bool _uploading = false, _sending = false;
  @override void dispose() { for (final c in [_name,_cuisine,_area,_desc,_hours,_phone,_galleryLinks,_dishName,_dishDesc,_dishPrice,_dishPhoto]) c.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('نشر مطعم')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text(nativeAndroid ? 'طلبك يروح للإدارة للمراجعة قبل ما يظهر بالتطبيق. الإضافة مجانية خلال الاختبار.' : 'النشر مجاني أول ${subscriptionSettings.freeMonths} أشهر. طلبك يروح للإدارة للمراجعة قبل ما يظهر بالتطبيق.',
              style: const TextStyle(height: 1.6)),
          const SizedBox(height: 16),
          TextField(controller: _name, decoration: _field('اسم المطعم')),
          const SizedBox(height: 12),
          TextField(controller: _cuisine, decoration: _field('نوع الأكل', hint: 'عراقي، شرقي، كافيه...')),
          const SizedBox(height: 12),
          TextField(controller: _area, decoration: _field('المنطقة / العنوان')),
          const SizedBox(height: 12),
          TextField(controller: _desc, maxLines: 3, decoration: _field('وصف المطعم')),
          const SizedBox(height: 12),
          TextField(controller: _hours, decoration: _field('أوقات الدوام', hint: 'يوميًا 11:00 – 23:00')),
          const SizedBox(height: 12),
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: _field('رقم المطعم')),
          TextField(controller: _galleryLinks, maxLines: 5,
              decoration: _field('روابط صور المطعم (حتى ١٠ صور، كل رابط بسطر)')),
          const SizedBox(height: 16),
          const Align(alignment: AlignmentDirectional.centerStart,
              child: Text('قائمة الأكل — أضف طبقاً بصورته',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          const SizedBox(height: 10),
          TextField(controller: _dishName, decoration: _field('اسم الطبق')),
          const SizedBox(height: 10),
          TextField(controller: _dishDesc, decoration: _field('وصف الطبق')),
          const SizedBox(height: 10),
          TextField(controller: _dishPrice, decoration: _field('سعر الطبق')),
          const SizedBox(height: 10),
          TextField(controller: _dishPhoto, decoration: _field('رابط صورة الطبق')),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _uploading ? null : () async {
              if (!await confirmContentRules(context) || !mounted) return;
              final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600);
              if (picked == null) return;
              setState(() => _uploading = true);
              final bytes = await picked.readAsBytes();
              final url = await FirebaseServiceExtras.uploadRestaurantPhoto(
                  bytes, '${DateTime.now().millisecondsSinceEpoch}.jpg');
              if (!mounted) return;
              setState(() { _uploading = false; _photoUrl = url; });
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(url != null ? 'انرفعت صورة المطعم وانحفظت' : 'ما انرفعت الصورة، تأكدي من تسجيل الدخول والاتصال')));
            },
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(_uploading ? 'جاري رفع الصورة…' : (_photoUrl != null ? 'تم رفع الصورة ✓' : 'إضافة صورة المطعم')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await requestUserLocation();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok ? 'تم تحديد موقع المطعم الحالي' : 'ما كدرنا نحدد الموقع')));
              setState(() {});
            },
            icon: const Icon(Icons.my_location_outlined),
            label: Text(userLat != null ? 'موقع المطعم محدد ✓' : 'تحديد موقع المطعم الحالي'),
          ),
          SwitchListTile(title: const Text('هل توجد أمسيات في المطعم؟'), value: _evenings,
              onChanged: (v) => setState(() => _evenings = v)),
          SwitchListTile(title: const Text('مناسب للمجموعات'), value: _groups,
              onChanged: (v) => setState(() => _groups = v)),
          SwitchListTile(title: const Text('توفر مواقف سيارات'), value: _parking,
              onChanged: (v) => setState(() => _parking = v)),
          SwitchListTile(title: const Text('مناسب للأطفال'), value: _kids,
              onChanged: (v) => setState(() => _kids = v)),
          SwitchListTile(title: const Text('جلسات خارجية (حديقة / تراس)'), value: _outdoor,
              onChanged: (v) => setState(() => _outdoor = v)),
          SwitchListTile(title: const Text('حجز طاولة متوفر'), value: _booking,
              onChanged: (v) => setState(() => _booking = v)),
          SwitchListTile(title: const Text('بيه توصيل'), value: _delivery,
              onChanged: (v) => setState(() => _delivery = v)),
          SwitchListTile(title: const Text('مناسب للعائلات'), value: _family,
              onChanged: (v) => setState(() => _family = v)),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _sending ? null : () async {
              if (_name.text.trim().isEmpty || _area.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('دخّل اسم المطعم والمنطقة على الأقل')));
                return;
              }
              if (!await confirmContentRules(context) || !mounted) return;
              final submission = RestaurantSubmission(
                Restaurant(
                  id: 'u${DateTime.now().millisecondsSinceEpoch}',
                  name: _name.text.trim(),
                  cuisine: _cuisine.text.trim().isEmpty ? 'مطعم' : _cuisine.text.trim(),
                  area: _area.text.trim(),
                  description: _desc.text.trim(),
                  priceLevel: '—', hasDelivery: _delivery, familyFriendly: _family, hasEvenings: _evenings, groupsFriendly: _groups, hasParking: _parking, kidsFriendly: _kids, outdoorSeating: _outdoor, hasBooking: _booking,
                  hours: _hours.text.trim().isEmpty ? '—' : _hours.text.trim(),
                  phone: _phone.text.trim(),
                  menu: _dishName.text.trim().isEmpty ? const [] : [
                    MenuItem(_dishName.text.trim(), _dishPrice.text.trim(),
                        description: _dishDesc.text.trim(),
                        photoUrl: _dishPhoto.text.trim().isEmpty ? null : _dishPhoto.text.trim()),
                  ], tags: const [], lat: userLat, lng: userLng, photoUrl: _photoUrl, galleryUrls: _galleryLinks.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).take(10).toList(),
                ),
                widget.ownerPhone,
              );
              setState(() => _sending = true);
              final saved = await FirebaseService.submitRestaurant({
                'name': _name.text.trim(),
                'cuisine': _cuisine.text.trim(),
                'area': _area.text.trim(),
                'description': _desc.text.trim(),
                'hours': _hours.text.trim(),
                'phone': _phone.text.trim(),
                'hasDelivery': _delivery, 'hasEvenings': _evenings, 'groupsFriendly': _groups, 'hasParking': _parking, 'kidsFriendly': _kids, 'outdoorSeating': _outdoor, 'hasBooking': _booking,
                'familyFriendly': _family,
                'priceLevel': '—',
                'tags': [],
                'menu': _dishName.text.trim().isEmpty ? [] : [{
                  'name': _dishName.text.trim(), 'description': _dishDesc.text.trim(),
                  'price': _dishPrice.text.trim(), 'photoUrl': _dishPhoto.text.trim(),
                }],
                'photoUrl': _photoUrl, 'galleryUrls': _galleryLinks.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).take(10).toList(),
                'lat': userLat,
                'lng': userLng,
              });
              if (!mounted) return;
              setState(() => _sending = false);
              if (!saved) {
                ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('تعذر إرسال طلب النشر. تأكد من حسابك والاتصال وحاول مرة ثانية.')));
                return;
              }
              restaurantSubmissions.insert(0, submission);
              _done(this.context, 'وصل طلب النشر للإدارة للمراجعة');
            },
            icon: const Icon(Icons.publish_outlined),
            label: const Text('إرسال للإدارة للمراجعة'),
            style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        ]),
      );
}

class RequestAdPage extends StatefulWidget {
  const RequestAdPage({super.key, required this.ownerPhone});
  final String ownerPhone;
  @override State<RequestAdPage> createState() => _RequestAdPageState();
}

class _RequestAdPageState extends State<RequestAdPage> {
  bool _sending = false;
  final _name = TextEditingController(), _details = TextEditingController();
  @override void dispose() { _name.dispose(); _details.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('إعلان مميز / مدفوع')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('الإعلان المميز يخلي مطعمك يظهر أول القائمة ويا علامة «إعلان مميز». الدفع والاتفاق يكون بالتواصل ويا الإدارة.',
              style: TextStyle(height: 1.6)),
          const SizedBox(height: 16),
          TextField(controller: _name, decoration: _field('اسم المطعم')),
          const SizedBox(height: 12),
          TextField(controller: _details, maxLines: 4,
              decoration: _field('تفاصيل الإعلان', hint: 'المدة المطلوبة وأي عرض خاص...')),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _sending ? null : () async {
              final name = _name.text.trim(), details = _details.text.trim();
              if (name.isEmpty) return;
              setState(() => _sending = true);
              final saved = await FirebaseService.requestAd(name, widget.ownerPhone, details);
              if (!mounted) return;
              setState(() => _sending = false);
              if (!saved) {
                ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('تعذر إرسال طلب الإعلان. تأكد من حسابك والاتصال وحاول مرة ثانية.')));
                return;
              }
              adRequests.insert(0, AdRequest(name, widget.ownerPhone, details));
              _done(this.context, 'وصل طلب الإعلان المميز للإدارة');
            },
            icon: const Icon(Icons.star_outline),
            label: const Text('إرسال الطلب للإدارة'),
            style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        ]),
      );
}

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});
  @override State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  String? _error;
  bool _busy = false;
  bool _existingAdmin = false;

  @override
  void initState() {
    super.initState();
    _restoreAdmin();
  }

  Future<void> _restoreAdmin() async {
    final ok = await FirebaseService.isVerifiedAdmin();
    if (mounted) setState(() => _existingAdmin = ok);
  }

  Future<void> _openAdmin() async {
    setState(() { _busy = true; _error = null; });
    final ok = _existingAdmin
        ? await FirebaseService.isVerifiedAdmin()
        : await FirebaseService.signInGoogleAdmin();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _existingAdmin = false;
        _error = 'لم يتم تأكيد صلاحية الإدارة. تأكد من تسجيل الدخول بحساب Google المصرح به والاتصال بالخادم.';
      });
      return;
    }
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AdminPage()));
  }

  @override Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('دخول الإدارة')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('دخول الإدارة منفصل عن حساب الزائر وصاحب المطعم. استخدم حساب Google المصرح به من مسؤول المشروع.',
              style: TextStyle(height: 1.6)),
          if (!FirebaseService.googleAdminAvailableOnPlatform && !_existingAdmin)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text('تسجيل Google للإدارة متاح الآن في نسخة الويب فقط. افتح الموقع بالمتصفح.'),
            ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy || (!FirebaseService.googleAdminAvailableOnPlatform && !_existingAdmin) ? null : _openAdmin,
            icon: const Icon(Icons.admin_panel_settings_outlined),
            label: Text(_busy ? 'جاري التحقق…' : _existingAdmin ? 'فتح لوحة الإدارة' : 'دخول الإدارة باستخدام Google'),
            style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        ]),
      );
}

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  late final _freeMonths = TextEditingController(text: '${subscriptionSettings.freeMonths}');
  late final _price = TextEditingController(text: subscriptionSettings.price);
  late final _fb = TextEditingController(text: subscriptionSettings.facebookUrl);
  late final _ig = TextEditingController(text: subscriptionSettings.instagramUrl);

  Widget _section(String title, IconData icon) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Row(children: [
          Icon(icon, color: kDarkGold), const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        ]),
      );

  final Map<String, TextEditingController> _replyControllers = {};
  final Set<String> _replying = {};
  bool _messagesLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    final rows = await FirebaseServiceMessages.loadAdminMessages();
    if (!mounted) return;
    setState(() {
      _messagesLoaded = true;
      if (rows.isNotEmpty) {
        adminMessages
          ..clear()
          ..addAll(rows.map((r) => AdminMessage(
                '${r['fromType'] ?? 'زائر'}',
                '${r['phone'] ?? ''}',
                '${r['text'] ?? ''}',
                id: r['id'] as String?,
                read: r['read'] == true,
                replyText: '${r['replyText'] ?? ''}',
              )));
      }
    });
  }

  Future<void> _sendReply(AdminMessage m) async {
    final controller = _replyControllers[m.id];
    final text = controller?.text.trim() ?? '';
    if (m.id == null || text.isEmpty || _replying.contains(m.id)) return;
    setState(() => _replying.add(m.id!));
    final ok = await FirebaseServiceMessages.replyAdminMessage(m.id!, text);
    if (!mounted) return;
    setState(() {
      _replying.remove(m.id);
      if (ok) {
        m.replyText = text;
        m.read = true;
        controller?.clear();
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok
        ? 'انرسل الرد، وراح يظهر عند صاحب الرسالة'
        : 'تعذر إرسال الرد. تأكد من الاتصال وحاول مرة ثانية.')));
  }

  late final Future<bool> _authorization = FirebaseService.isVerifiedAdmin();
  final String? _authorizedUid = FirebaseService.currentUser?.uid;
  late final Stream<User?> _adminAuthChanges = FirebaseService.authChanges;
  
  @override
  void dispose() {
    for (final c in _replyControllers.values) c.dispose();
    _freeMonths.dispose();
    _price.dispose();
    _fb.dispose();
    _ig.dispose();
    super.dispose();
  }

  @override Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: _adminAuthChanges,
        builder: (context, auth) {
          if (auth.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return FutureBuilder<bool>(
            future: _authorization,
            builder: (context, authorization) {
              if (authorization.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }
              if (authorization.data != true || auth.data?.uid != _authorizedUid ||
                  _authorizedUid == null || FirebaseService.currentUser?.uid != _authorizedUid) {
                return Scaffold(
                  appBar: AppBar(title: const Text('لوحة الأدمن')),
                  body: const Center(child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('صلاحية الإدارة غير مؤكدة. ارجع إلى حسابك وتحقق من تسجيل الدخول.'),
                  )),
                );
              }
              return _buildAuthorized(context);
            },
          );
        },
      );

  Future<void> _signOutAdmin() async {
    final ok = await FirebaseServiceExtras.signOut();
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تسجيل الخروج.')));
    }
  }

  Widget _buildAuthorized(BuildContext context) {
    final unread = adminMessages.where((m) => !m.read).length;
    return Scaffold(
      appBar: AppBar(title: const Text('لوحة الأدمن'), actions: [
        IconButton(onPressed: _signOutAdmin, icon: const Icon(Icons.logout), tooltip: 'تسجيل الخروج'),
      ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          Chip(label: Text('رسائل جديدة: $unread')),
          Chip(label: Text('طلبات مطاعم: ${restaurantSubmissions.where((s) => s.status == 'قيد المراجعة').length}')),
          Chip(label: Text('طلبات إعلانات: ${adRequests.where((a) => a.status == 'قيد المراجعة').length}')),
          Chip(label: Text('مطاعم منشورة: ${allRestaurants.length}')),
        ]),
        _section('الرسائل الواصلة', Icons.mail_outline),
        if (!_messagesLoaded) const Center(child: CircularProgressIndicator()),
        if (_messagesLoaded && adminMessages.isEmpty) const Text('ماكو رسائل.'),
        for (final m in adminMessages)
          Card(child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(m.read ? Icons.mail_outline : Icons.mark_email_unread_outlined, color: kDarkGold),
                const SizedBox(width: 8),
                Expanded(child: Text('${m.from} • ${m.phone}',
                    style: const TextStyle(fontWeight: FontWeight.bold))),
                if (!m.read)
                  IconButton(
                    icon: const Icon(Icons.done_all),
                    tooltip: 'تعليم كمقروءة',
                    onPressed: () async {
                      if (m.id != null) {
                        await FirebaseServiceMessages.markAdminMessageRead(m.id!);
                      }
                      if (mounted) setState(() => m.read = true);
                    },
                  ),
              ]),
              const SizedBox(height: 4),
              Text(m.text),
              if (m.replyText.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Icon(Icons.reply, color: kDarkGold, size: 18),
                  const SizedBox(width: 6),
                  const Text('ردك', style: TextStyle(fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 4),
                Text(m.replyText),
              ],
              if (m.id != null) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _replyControllers.putIfAbsent(m.id!, TextEditingController.new),
                  maxLines: 3,
                  decoration: _field(m.replyText.trim().isEmpty
                      ? 'اكتب الرد هنا، ويوصل لصاحب الرسالة داخل التطبيق'
                      : 'رد جديد يبدّل الرد السابق'),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _replying.contains(m.id) ? null : () => _sendReply(m),
                  icon: const Icon(Icons.send_outlined),
                  label: Text(_replying.contains(m.id) ? 'جاري الإرسال…' : 'إرسال الرد'),
                  style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black),
                ),
              ],
            ]),
          )),
        _section('طلبات إضافة المطاعم', Icons.storefront_outlined),
        if (restaurantSubmissions.isEmpty) const Text('ماكو طلبات نشر بعد.'),
        for (final s in restaurantSubmissions)
          Card(child: ListTile(
            title: Text('${s.restaurant.name} — ${s.status}'),
            subtitle: Text('${s.restaurant.cuisine} • ${s.restaurant.area}\nصاحب المطعم: ${s.ownerPhone}'),
            trailing: s.status != 'قيد المراجعة' ? null : Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.check_circle, color: Colors.green), tooltip: 'موافقة ونشر',
                  onPressed: () => setState(() { s.status = 'منشور'; allRestaurants.add(s.restaurant); })),
              IconButton(icon: const Icon(Icons.cancel, color: Colors.red), tooltip: 'رفض',
                  onPressed: () => setState(() => s.status = 'مرفوض')),
            ]),
          )),
        _section('الإعلانات المميزة / المدفوعة', Icons.star_outline),
        if (adRequests.isEmpty) const Text('ماكو طلبات إعلانات بعد.'),
        for (final a in adRequests)
          Card(child: ListTile(
            title: Text('${a.restaurantName} — ${a.status}'),
            subtitle: Text('${a.details}\nصاحب المطعم: ${a.ownerPhone}'),
            trailing: a.status != 'قيد المراجعة' ? null : Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.check_circle, color: Colors.green), tooltip: 'موافقة وتمييز',
                  onPressed: () => setState(() {
                        a.status = 'مفعّل';
                        final i = allRestaurants.indexWhere((r) => r.name == a.restaurantName);
                        if (i >= 0) allRestaurants[i] = allRestaurants[i].copyWith(featured: true);
                      })),
              IconButton(icon: const Icon(Icons.cancel, color: Colors.red), tooltip: 'رفض',
                  onPressed: () => setState(() => a.status = 'مرفوض')),
            ]),
          )),
        _section('تمييز المطاعم المنشورة', Icons.workspace_premium_outlined),
        for (final r in allRestaurants)
          SwitchListTile(
            title: Text(r.name),
            subtitle: Text(r.featured ? 'إعلان مميز مفعّل' : 'نشر عادي'),
            value: r.featured,
            onChanged: (v) => setState(() {
              final i = allRestaurants.indexOf(r);
              allRestaurants[i] = r.copyWith(featured: v);
            }),
          ),
        _section('صلاحية المطاعم', Icons.event_available_outlined),
        const Text('الأدمن يحدد مدى صلاحية كل مطعم. عند الانتهاء يختفي من العرض العام وتبقى بياناته محفوظة، وما تنمسح إلا إذا الأدمن مسحها بنفسه.'),
        const SizedBox(height: 8),
        for (final r in allRestaurants)
          Card(child: ListTile(
            title: Text(r.name),
            subtitle: Text(r.validUntil == null
                ? 'الصلاحية: غير محددة'
                : 'الصلاحية حتى: ${r.validUntil!.year}-${r.validUntil!.month.toString().padLeft(2, '0')}-${r.validUntil!.day.toString().padLeft(2, '0')}${r.isExpired ? ' — منتهية (البيانات محفوظة)' : ''}'),
            trailing: PopupMenuButton<String>(
              tooltip: 'تحديد الصلاحية',
              onSelected: (v) => setState(() {
                final i = allRestaurants.indexOf(r);
                if (v == 'delete') {
                  allRestaurants.removeAt(i);
                } else {
                  final months = int.parse(v);
                  final base = (r.validUntil != null && !r.isExpired) ? r.validUntil! : DateTime.now();
                  allRestaurants[i] = r.copyWith(
                      validUntil: DateTime(base.year, base.month + months, base.day));
                }
              }),
              itemBuilder: (_) => const [
                PopupMenuItem(value: '1', child: Text('صلاحية شهر')),
                PopupMenuItem(value: '3', child: Text('صلاحية ٣ أشهر')),
                PopupMenuItem(value: '6', child: Text('صلاحية ٦ أشهر')),
                PopupMenuItem(value: '12', child: Text('صلاحية سنة')),
                PopupMenuItem(value: 'delete', child: Text('مسح البيانات نهائياً')),
              ],
            ),
          )),
        _section('الأماكن التاريخية', Icons.account_balance_outlined),
        Text('عدد الأماكن التاريخية: ${allHistoricalPlaces.length} — تكدر تضيف مكاناً جديداً أو تعدّل الموجود من هنا، وينحفظ بقاعدة البيانات.'),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: () async {
            await Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AdminHistoricalFormPage()));
            if (mounted) setState(() {});
          },
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('إضافة / تعديل مكان تاريخي'),
          style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black),
        ),
        _section('الاشتراك والدفع', Icons.payments_outlined),
        TextField(controller: _freeMonths, keyboardType: TextInputType.number,
            decoration: _field('أشهر النشر المجاني')),
        const SizedBox(height: 12),
        TextField(controller: _price,
            decoration: _field('سعر الاشتراك بعد الفترة المجانية', hint: 'مثال: ٢٥ ألف دينار شهرياً')),
        const SizedBox(height: 12),
        TextField(controller: _fb, decoration: _field('رابط فيسبوك الإدارة')),
        const SizedBox(height: 12),
        TextField(controller: _ig, decoration: _field('رابط إنستغرام الإدارة')),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () => setState(() {
            subscriptionSettings.freeMonths = int.tryParse(_freeMonths.text.trim()) ?? 6;
            subscriptionSettings.price = _price.text.trim();
            subscriptionSettings.facebookUrl = _fb.text.trim();
            subscriptionSettings.instagramUrl = _ig.text.trim();
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('انحفظت إعدادات الاشتراك والدفع')));
          }),
          icon: const Icon(Icons.save_outlined),
          label: const Text('حفظ الإعدادات'),
          style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
        ),
        const SizedBox(height: 12),
        const Text('الرسائل الواصلة تنقرأ من قاعدة البيانات، وردك عليها يظهر عند صاحب الرسالة بصفحة مراسلة الإدارة.',
            style: TextStyle(height: 1.6)),
      ]),
    );
  }
}

// ---------- تقييم بالنجوم ----------
class _RatingStars extends StatefulWidget {
  const _RatingStars({required this.restaurantId});
  final String restaurantId;
  @override
  State<_RatingStars> createState() => _RatingStarsState();
}

class _RatingStarsState extends State<_RatingStars> {
  int _mine = 0;
  double _average = 0;

  @override
  void initState() {
    super.initState();
    FirebaseServiceMore.averageRating(widget.restaurantId).then((v) {
      if (mounted) setState(() => _average = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('قيّم المكان: ', style: TextStyle(fontWeight: FontWeight.bold)),
        for (var i = 1; i <= 5; i++)
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(i <= _mine ? Icons.star : Icons.star_border, color: kDarkGold),
            onPressed: () async {
              if (FirebaseService.verifiedUser == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('سجّل دخول برقم الموبايل حتى تقيّم')));
                return;
              }
              if (!await confirmContentRules(context) || !mounted) return;
              setState(() => _mine = i);
              await FirebaseServiceMore.rateRestaurant(widget.restaurantId, i);
              final v = await FirebaseServiceMore.averageRating(widget.restaurantId);
              if (mounted) setState(() => _average = v);
            },
          ),
        if (_average > 0) Text('(${_average.toStringAsFixed(1)})'),
      ],
    );
  }
}

// ---------- الأماكن التاريخية ----------
final List<HistoricalPlace> allHistoricalPlaces = List.of(demoHistoricalPlaces);

/// Firebase documents override the matching curated entry, not create a duplicate.
/// Bundled photos and their credits are retained only for an unchanged URL.
void mergeHistoricalPlace(Map<String, dynamic> data) {
  final id = data['id'];
  final name = data['name'];
  final city = data['city'];
  final imageUrl = data['imageUrl'];
  final lat = data['lat'] is num ? (data['lat'] as num).toDouble() : null;
  final lng = data['lng'] is num ? (data['lng'] as num).toDouble() : null;
  if (id is! String || id.isEmpty || name is! String || name.trim().isEmpty ||
      city is! String || city.trim().isEmpty || imageUrl is! String ||
      lat == null || lng == null || !lat.isFinite || !lng.isFinite ||
      lat.abs() > 90 || lng.abs() > 180) return;
  HistoricalPlace? curated;
  for (final p in demoHistoricalPlaces) {
    if (p.id == id) { curated = p; break; }
  }
  final samePhoto = curated != null && imageUrl == curated.imageUrl;
  final sameCity = curated != null && city == curated.city;
  final place = HistoricalPlace(
    id: id, name: name, city: city,
    era: (data['era'] as String?) ?? '',
    description: (data['description'] as String?) ?? '',
    imageUrl: imageUrl,
    galleryUrls: (data['galleryUrls'] is List)
        ? (data['galleryUrls'] as List).whereType<String>().toList() : const [],
    lat: lat, lng: lng,
    governorate: sameCity ? curated!.governorate : city,
    category: curated?.category ?? '',
    imageAsset: samePhoto ? curated!.imageAsset : null,
    photoCredit: samePhoto ? curated!.photoCredit : '',
    photoLicense: samePhoto ? curated!.photoLicense : '',
    photoLicenseUrl: samePhoto ? curated!.photoLicenseUrl : '',
    photoSourceUrl: samePhoto ? curated!.photoSourceUrl : '',
    photoDate: samePhoto ? curated!.photoDate : '',
    referenceUrl: curated?.referenceUrl ?? '',
    visitNote: curated?.visitNote ?? '',
  );
  final index = allHistoricalPlaces.indexWhere((p) => p.id == id);
  if (index == -1) {
    allHistoricalPlaces.add(place);
  } else {
    allHistoricalPlaces[index] = place;
  }
}


class HistoricalPlacesPage extends StatefulWidget {
  const HistoricalPlacesPage({super.key});
  @override
  State<HistoricalPlacesPage> createState() => _HistoricalPlacesPageState();
}

class _HistoricalPlacesPageState extends State<HistoricalPlacesPage> {
  String _query = '';
  String? _governorate;

  String _region(HistoricalPlace h) => h.governorate.isNotEmpty
      ? h.governorate : h.city;

  String _normalize(String value) => value.trim().toLowerCase()
      .replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ى', 'ي')
      .replaceAll(RegExp('[\u064B-\u065F]'), '');
  @override
  void initState() {
    super.initState();
    FirebaseServiceMore.loadHistoricalPlaces().then((rows) {
      if (!mounted || rows.isEmpty) return;
      setState(() {
        for (final d in rows) mergeHistoricalPlace(d);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final regions = allHistoricalPlaces.map(_region).where((r) => r.isNotEmpty).toSet().toList()..sort();
    final query = _normalize(_query);
    final places = allHistoricalPlaces.where((h) =>
        (_governorate == null || _region(h) == _governorate) &&
        _normalize('${h.name} ${h.city} ${h.category} ${h.era}').contains(query)).toList();
    if (userLat != null && userLng != null) {
      places.sort((a, b) {
        final da = (userLat == null) ? 1e9 : Geolocator.distanceBetween(userLat!, userLng!, a.lat, a.lng);
        final db = (userLat == null) ? 1e9 : Geolocator.distanceBetween(userLat!, userLng!, b.lat, b.lng);
        return da.compareTo(db);
      });
    }
    return Scaffold(
      appBar: AppBar(title: const Text('أماكن تاريخية عراقية')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(children: [
            TextField(
              decoration: const InputDecoration(labelText: 'ابحث عن معلم تاريخي',
                  prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _governorate ?? '',
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'المحافظة'),
              items: [
                const DropdownMenuItem(value: '', child: Text('جميع المحافظات')),
                for (final region in regions)
                  DropdownMenuItem(value: region, child: Text(region)),
              ],
              onChanged: (v) => setState(() => _governorate = v == '' ? null : v),
            ),
            const SizedBox(height: 8),
            Text('${places.length} معلم تاريخي • تأكد من إمكانية الزيارة قبل الانطلاق'),
          ]),
        ),
        Expanded(child: places.isEmpty
            ? const Center(child: Text('ماكو أماكن تطابق البحث'))
            : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: places.length,
        itemBuilder: (context, i) {
          final h = places[i];
          final km = userLat == null || userLng == null
              ? null
              : Geolocator.distanceBetween(userLat!, userLng!, h.lat, h.lng) / 1000;
          return Card(
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.only(bottom: 16),
            child: InkWell(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => HistoricalDetailPage(place: h))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HistoricalPhoto(place: h, imageUrl: h.imageUrl, height: 190, primary: true),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(h.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('${h.city} • ${h.era}${km != null ? ' • يبعد ${km.toStringAsFixed(0)} كم' : ''}',
                            style: TextStyle(color: kDarkGold, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(h.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                        if (h.photoCredit.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text('${h.photoCredit} • ${h.photoLicense}',
                            style: TextStyle(color: kMuted, fontSize: 11)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      )),
      ]),
    );
  }
}

class HistoricalPhoto extends StatelessWidget {
  const HistoricalPhoto({super.key, required this.place, required this.imageUrl,
    required this.height, this.primary = false});
  final HistoricalPlace place;
  final String imageUrl;
  final double height;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    Widget fallback() => SizedBox(
      width: double.infinity, height: height,
      child: ColoredBox(color: kLightGold, child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_not_supported_outlined, size: 44, color: kDarkGold),
          const Text('تعذر تحميل صورة المكان', style: TextStyle(color: Colors.black87)),
        ],
      )),
    );
    Widget network() => imageUrl.trim().isEmpty ? fallback() : Image.network(
      imageUrl, width: double.infinity, height: height, fit: BoxFit.cover,
      semanticLabel: place.name, errorBuilder: (_, __, ___) => fallback());
    if (primary && place.imageAsset != null) {
      return Image.asset(place.imageAsset!, width: double.infinity, height: height,
        fit: BoxFit.cover, semanticLabel: place.name,
        errorBuilder: (_, __, ___) => network());
    }
    return network();
  }
}

class HistoricalDetailPage extends StatelessWidget {
  const HistoricalDetailPage({super.key, required this.place});
  final HistoricalPlace place;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(place.name)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _HistoricalGallery(place: place),
          const SizedBox(height: 16),
          Text(place.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('${place.city} • ${place.era}',
              style: TextStyle(color: kDarkGold, fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 12),
          Text(place.description, style: const TextStyle(fontSize: 16, height: 1.7)),
          const SizedBox(height: 12),
          Text(place.visitNote.isNotEmpty ? place.visitNote :
              'تأكد من أوقات الزيارة وإمكانية الوصول قبل الانطلاق. موقع الخريطة تقريبي.',
              style: TextStyle(color: kMuted, height: 1.5)),
          if (place.photoCredit.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('الصورة: ${place.photoCredit} • ${place.photoLicense}'),
            if (place.photoDate.isNotEmpty) Text('تاريخ الصورة بحسب المصدر: ${place.photoDate}'),
            const Text('تم تصغير الصورة لتناسب العرض.'),
            Wrap(children: [
              TextButton(onPressed: () => launchUrl(Uri.parse(place.photoSourceUrl),
                  mode: LaunchMode.externalApplication), child: const Text('مصدر الصورة')),
              TextButton(onPressed: () => launchUrl(Uri.parse(place.photoLicenseUrl),
                  mode: LaunchMode.externalApplication), child: const Text('ترخيص الصورة')),
              if (place.referenceUrl.isNotEmpty)
                TextButton(onPressed: () => launchUrl(Uri.parse(place.referenceUrl),
                    mode: LaunchMode.externalApplication), child: const Text('مرجع تاريخي')),
            ]),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black),
            onPressed: () => showDirectionsChooser(context, place.lat, place.lng, place.name),
            icon: const Icon(Icons.directions_outlined),
            label: const Text('الاتجاهات إلى المكان'),
          ),
        ],
      ),
    );
  }
}

// ---------- الخريطة ----------
class MapPage extends StatelessWidget {
  const MapPage({super.key, this.city});
  final String? city;

  @override
  Widget build(BuildContext context) {
    final restaurants = visibleRestaurants.where((r) => !r.isDemo && !r.isExpired && r.lat != null && r.lng != null && matchesDiscoveryCity(city, r.city ?? r.area)).toList();
    final places = allHistoricalPlaces.where((h) => matchesDiscoveryCity(city, h.city)).toList();
    final cityCenter = city == null ? null : restaurants.isNotEmpty
        ? ll.LatLng(restaurants.first.lat!, restaurants.first.lng!)
        : places.isNotEmpty ? ll.LatLng(places.first.lat, places.first.lng) : null;
    final center = cityCenter ?? ll.LatLng(userLat ?? 33.3152, userLng ?? 44.3661);
    return Scaffold(
      appBar: AppBar(title: Text(city == null ? 'خريطة الأماكن' : 'خريطة $city')),
      body: Stack(children: [
        FlutterMap(
        options: MapOptions(initialCenter: center, initialZoom: cityCenter != null ? 10 : userLat == null ? 6 : 12),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'iq.wain.nrouh',
          ),
          const RichAttributionWidget(attributions: [
            TextSourceAttribution('OpenStreetMap contributors'),
          ]),
          MarkerLayer(markers: [
            if (userLat != null)
              Marker(
                point: ll.LatLng(userLat!, userLng!),
                width: 44, height: 44,
                child: const Icon(Icons.my_location, color: Colors.blue, size: 36),
              ),
            for (final r in restaurants)
              Marker(
                point: ll.LatLng(r.lat!, r.lng!),
                width: 44, height: 44,
                child: GestureDetector(
                  onTap: () => ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(r.name))),
                  child: Icon(Icons.restaurant, color: kDarkGold, size: 34),
                ),
              ),
            for (final h in places)
              Marker(
                point: ll.LatLng(h.lat, h.lng),
                width: 44, height: 44,
                child: GestureDetector(
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => HistoricalDetailPage(place: h))),
                  child: const Icon(Icons.account_balance, color: Colors.brown, size: 32),
                ),
              ),
          ]),
        ],
        ),
        PositionedDirectional(
          top: 12, start: 12,
          child: Card(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text('🍽 مطعم   🏛 مكان تاريخي   📍 موقعك\nالمطاعم التجريبية لا تظهر على الخريطة.',
                style: TextStyle(color: kInk, fontSize: 12)),
          )),
        ),
      ]),
    );
  }
}

// ---------- الإشعارات ----------
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    FirebaseServiceMore.loadNotifications().then((rows) {
      if (mounted) setState(() { _items = rows; _loading = false; });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات والعروض')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('بعد ماكو إشعارات. العروض والأمسيات القريبة منك راح تظهر هنا.',
                      textAlign: TextAlign.center)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  itemBuilder: (context, i) => Card(
                    child: ListTile(
                      leading: Icon(Icons.notifications_outlined, color: kDarkGold),
                      title: Text((_items[i]['title'] as String?) ?? ''),
                      subtitle: Text((_items[i]['body'] as String?) ?? ''),
                    ),
                  ),
                ),
    );
  }
}

// ---------- إدارة الأماكن التاريخية (الأدمن) ----------
class AdminHistoricalFormPage extends StatefulWidget {
  const AdminHistoricalFormPage({
    super.key, this.pickPhoto, this.uploadPhoto, this.savePlace, this.loadPlaces,
  });
  // Injectable operations keep the real form testable without production writes.
  final Future<XFile?> Function()? pickPhoto;
  final Future<String?> Function(Uint8List, String, String)? uploadPhoto;
  final Future<bool> Function(String, Map<String, dynamic>)? savePlace;
  final Future<List<Map<String, dynamic>>> Function()? loadPlaces;

  @override
  State<AdminHistoricalFormPage> createState() => _AdminHistoricalFormPageState();
}

class _AdminHistoricalFormPageState extends State<AdminHistoricalFormPage> {
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _era = TextEditingController();
  final _desc = TextEditingController();
  final _image = TextEditingController();
  final _gallery = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _scroll = ScrollController();
  late String _draftId;
  HistoricalPlace? _editing;
  bool _uploading = false;
  bool _saving = false;
  bool _loading = true;
  bool get _busy => _uploading || _saving;

  @override
  void initState() {
    super.initState();
    _draftId = _newId();
    _loadPlaces();
  }

  String _newId() {
    final random = Random.secure();
    return 'h-${DateTime.now().microsecondsSinceEpoch}-${random.nextInt(1 << 30)}';
  }

  Future<void> _loadPlaces() async {
    try {
      final rows = await (widget.loadPlaces ?? FirebaseServiceMore.loadHistoricalPlaces)();
      if (!mounted) return;
      for (final row in rows) { mergeHistoricalPlace(row); }
    } catch (_) {
      if (mounted) _notice('تعذر تحميل الأماكن المحفوظة. جرّب إعادة فتح الصفحة.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  bool _validLink(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
  }

  ({String mime, String extension})? _imageFormat(Uint8List bytes) {
    if (bytes.length >= 3 && bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255) {
      return (mime: 'image/jpeg', extension: 'jpg');
    }
    const png = [137, 80, 78, 71, 13, 10, 26, 10];
    if (bytes.length >= png.length &&
        List.generate(png.length, (i) => bytes[i] == png[i]).every((v) => v)) {
      return (mime: 'image/png', extension: 'png');
    }
    if (bytes.length >= 12 && String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP') {
      return (mime: 'image/webp', extension: 'webp');
    }
    return null;
  }

  Future<void> _upload() async {
    if (_busy) return;
    setState(() => _uploading = true);
    try {
      final picked = await (widget.pickPhoto ?? () => ImagePicker()
          .pickImage(source: ImageSource.gallery, maxWidth: 1600))();
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final format = _imageFormat(bytes);
      if (format == null || bytes.length >= 5 * 1024 * 1024) {
        _notice('اختار صورة JPG أو PNG أو WebP أصغر من ٥ ميغابايت.');
        return;
      }
      final fileName = 'historical-${_newId()}.${format.extension}';
      final url = await (widget.uploadPhoto ?? (data, name, mime) =>
          FirebaseServiceExtras.uploadRestaurantPhoto(data, name, contentType: mime))
          (bytes, fileName, format.mime);
      if (!mounted) return;
      if (url == null || !_validLink(url)) {
        _notice('ما انرفعت الصورة. تحقق من الاتصال وتسجيل الدخول، أو الصق رابط صورة.');
        return;
      }
      setState(() => _image.text = url);
      _notice('انرفعت الصورة. كمّل البيانات واضغط حفظ المكان.');
    } catch (_) {
      _notice('تعذر فتح أو رفع الصورة. جرّب مرة ثانية.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _edit(HistoricalPlace place) {
    if (_busy) return;
    setState(() {
      _editing = place;
      _name.text = place.name; _city.text = place.city; _era.text = place.era;
      _desc.text = place.description; _image.text = place.imageUrl;
      _gallery.text = place.galleryUrls.join('\n');
      _lat.text = place.lat.toString(); _lng.text = place.lng.toString();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _newPlace() {
    if (_busy) return;
    setState(() {
      _editing = null;
      _draftId = _newId();
      for (final field in [_name, _city, _era, _desc, _image, _gallery, _lat, _lng]) {
        field.clear();
      }
    });
  }

  Future<void> _save() async {
    if (_busy || _loading) return;
    final name = _name.text.trim();
    final city = _city.text.trim();
    final image = _image.text.trim();
    final gallery = _gallery.text.split('\n')
        .map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (name.isEmpty || city.isEmpty || _era.text.trim().isEmpty || _desc.text.trim().isEmpty) {
      _notice('كمّل اسم المكان والمدينة والحقبة والمعلومات.');
      return;
    }
    if (!_validLink(image) || gallery.length > 4 || gallery.any((url) => !_validLink(url))) {
      _notice('أضف رابط صورة HTTPS صالحاً، وبحد أقصى ٤ صور إضافية.');
      return;
    }
    if (lat == null || lng == null || !lat.isFinite || !lng.isFinite ||
        lat.abs() > 90 || lng.abs() > 180) {
      _notice('أدخل إحداثيات المكان الصحيحة حتى يظهر بالخريطة.');
      return;
    }
    final id = _editing?.id ?? _draftId;
    final data = <String, dynamic>{
      'name': name, 'city': city, 'era': _era.text.trim(),
      'description': _desc.text.trim(), 'imageUrl': image,
      'galleryUrls': gallery, 'lat': lat, 'lng': lng,
    };
    setState(() => _saving = true);
    var committed = false;
    try {
      final saved = await (widget.savePlace ?? FirebaseServiceMore.saveHistoricalPlace)(id, data);
      if (!mounted) return;
      if (!saved) {
        _notice('ما انحفظ المكان بقاعدة البيانات. البيانات بعدها بالنموذج؛ جرّب مرة ثانية.');
        return;
      }
      mergeHistoricalPlace({...data, 'id': id});
      committed = true;
      _notice('انحفظ المكان التاريخي بقاعدة البيانات.');
      Navigator.of(context).pop(true);
    } catch (_) {
      _notice('تعذر حفظ المكان. البيانات بعدها بالنموذج؛ جرّب مرة ثانية.');
    } finally {
      if (mounted && !committed) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final field in [_name, _city, _era, _desc, _image, _gallery, _lat, _lng]) {
      field.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(_editing == null ? 'إضافة مكان تاريخي' : 'تعديل مكان تاريخي')),
        body: ListView(
          controller: _scroll,
          padding: const EdgeInsets.all(20),
          children: [
            if (_editing != null)
              TextButton.icon(onPressed: _busy ? null : _newPlace,
                  icon: const Icon(Icons.add), label: const Text('إضافة مكان جديد')),
            TextField(key: const Key('historical-name'), controller: _name, enabled: !_busy, decoration: _field('اسم المكان')),
            const SizedBox(height: 12),
            TextField(key: const Key('historical-city'), controller: _city, enabled: !_busy, decoration: _field('المدينة / المحافظة')),
            const SizedBox(height: 12),
            TextField(key: const Key('historical-era'), controller: _era, enabled: !_busy, decoration: _field('الحقبة التاريخية', hint: 'مثال: العهد العباسي')),
            const SizedBox(height: 12),
            TextField(key: const Key('historical-desc'), controller: _desc, enabled: !_busy, maxLines: 4, decoration: _field('معلومات عن المكان')),
            const SizedBox(height: 12),
            TextField(key: const Key('historical-image'), controller: _image, enabled: !_busy, decoration: _field('رابط صورة المكان')),
            const SizedBox(height: 12),
            TextField(key: const Key('historical-gallery'), controller: _gallery, enabled: !_busy, maxLines: 4,
                decoration: _field('روابط صور إضافية (حتى ٤، كل رابط بسطر)')),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('historical-upload'),
              onPressed: _busy ? null : _upload,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(_uploading ? 'جاري رفع الصورة…' : 'إضافة صورة من عندك'),
            ),
            const SizedBox(height: 12),
            TextField(key: const Key('historical-lat'), controller: _lat, enabled: !_busy,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: _field('خط العرض', hint: 'مثال: 33.3152')),
            const SizedBox(height: 12),
            TextField(key: const Key('historical-lng'), controller: _lng, enabled: !_busy,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: _field('خط الطول', hint: 'مثال: 44.3661')),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('historical-save'),
              style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: _busy || _loading ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(_saving ? 'جاري حفظ المكان…' : 'حفظ المكان التاريخي'),
            ),
            const SizedBox(height: 20),
            const Text('الأماكن الحالية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (_loading) const LinearProgressIndicator(),
            for (final h in allHistoricalPlaces)
              ListTile(
                leading: Icon(Icons.account_balance_outlined, color: kDarkGold),
                title: Text(h.name),
                subtitle: Text('${h.city} • ${h.era}'),
                trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'تعديل',
                  onPressed: _busy || _loading ? null : () => _edit(h),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------- معرض صور المكان التاريخي (٥ صور) ----------
class _HistoricalGallery extends StatefulWidget {
  const _HistoricalGallery({required this.place});
  final HistoricalPlace place;
  @override
  State<_HistoricalGallery> createState() => _HistoricalGalleryState();
}

class _HistoricalGalleryState extends State<_HistoricalGallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final images = <String>{
      widget.place.imageUrl,
      ...widget.place.galleryUrls,
    }.where((u) => u.isNotEmpty).take(5).toList();
    if (images.isEmpty) images.add(widget.place.imageUrl);
    if (images.length == 1) {
      return ClipRRect(borderRadius: BorderRadius.circular(20),
        child: HistoricalPhoto(place: widget.place, imageUrl: images.first,
          height: 260, primary: true));
    }
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 260,
            child: PageView.builder(
            key: ValueKey(_index),
            controller: PageController(initialPage: _index),
              itemCount: images.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => HistoricalPhoto(
                place: widget.place, imageUrl: images[i], height: 260, primary: i == 0,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < images.length; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _index ? kGold : kMuted.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text('صورة ${_index + 1} من ${images.length} — اسحب لعرض باقي الصور',
            style: TextStyle(color: kMuted, fontSize: 13)),
      ],
    );
  }
}

// ---------- اختيار تطبيق الخرائط حسب الجهاز ----------
Future<void> showDirectionsChooser(
    BuildContext context, double lat, double lng, String name) async {
  final options = <(String, IconData, String)>[
    ('Waze (ويزو)', Icons.navigation_outlined,
        'https://waze.com/ul?ll=$lat,$lng&navigate=yes'),
    ('خرائط Google', Icons.map_outlined,
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
    ('خرائط Apple', Icons.explore_outlined,
        'https://maps.apple.com/?daddr=$lat,$lng&q=${Uri.encodeComponent(name)}'),
    ('تطبيق الخرائط الافتراضي بالجهاز', Icons.place_outlined,
        'geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(name)})'),
  ];
  await showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الاتجاهات إلى $name',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('اختار تطبيق الخرائط الموجود بجهازك',
                style: TextStyle(color: kMuted)),
            const SizedBox(height: 12),
            for (final (label, icon, url) in options)
              ListTile(
                leading: Icon(icon, color: kDarkGold),
                title: Text(label),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final ok = await launchUrl(Uri.parse(url),
                      mode: LaunchMode.externalApplication);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('ما كدرنا نفتح $label، جرّب تطبيقاً ثانياً')));
                  }
                },
              ),
          ],
        ),
      ),
    ),
  );
}

// ---------- معرض صور عام ----------
class _PhotoCarousel extends StatefulWidget {
  const _PhotoCarousel({required this.urls});
  final List<String> urls;
  @override
  State<_PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<_PhotoCarousel> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final images = widget.urls.where((u) => u.isNotEmpty).toList();
    if (images.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 240,
          child: PageView.builder(
            key: ValueKey(_index),
            controller: PageController(initialPage: _index),
            itemCount: images.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => Image.network(images[i],
                height: 240, width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(height: 240, color: kLightGold,
                    child: Icon(Icons.photo_outlined, size: 64, color: kDarkGold))),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(icon: Icon(Icons.chevron_right, color: kDarkGold),
            onPressed: _index > 0 ? () => setState(() => _index--) : null),
        Text('صورة ${_index + 1} من ${images.length}',
            style: TextStyle(color: kMuted, fontSize: 13)),
        IconButton(icon: Icon(Icons.chevron_left, color: kDarkGold),
            onPressed: _index < images.length - 1 ? () => setState(() => _index++) : null),
      ]),
    ]);
  }
}

// ---------- الأكلات: بحث حسب الوجبة ----------
class DishesPage extends StatefulWidget {
  const DishesPage({super.key, required this.favRestaurants, required this.onToggleRestaurant,
    this.city, this.onCityChanged, this.onBack});
  final Set<String> favRestaurants;
  final void Function(String id) onToggleRestaurant;
  final String? city;
  final ValueChanged<String?>? onCityChanged;
  final VoidCallback? onBack;
  @override
  State<DishesPage> createState() => _DishesPageState();
}

class _DishesPageState extends State<DishesPage> {
  String _query = dishQuery.value;
  final _searchController = TextEditingController(text: dishQuery.value);
  double? _maxKm;
  bool _openNow = false, _family = false, _groups = false;
  bool _parking = false, _kids = false, _outdoor = false;

  @override
  void dispose() { _searchController.dispose(); super.dispose(); }

  void _clearFilters() => setState(() {
    _query = ''; dishQuery.value = ''; _searchController.clear(); _maxKm = null;
    _openNow = _family = _groups = _parking = _kids = _outdoor = false;
  });

  @override
  Widget build(BuildContext context) {
    final q = _query.trim();
    final results = visibleRestaurants.where((r) {
      if (!_matchesRestaurant(r, q, widget.city)) return false;
      if (_maxKm != null && (distanceKm(r) == null || distanceKm(r)! > _maxKm!)) return false;
      if (_openNow && !isOpenNow(r)) return false;
      if (_family && !r.familyFriendly) return false;
      if (_groups && !r.groupsFriendly) return false;
      if (_parking && !r.hasParking) return false;
      if (_kids && !r.kidsFriendly) return false;
      if (_outdoor && !r.outdoorSeating) return false;
      return true;
    }).toList()..sort(_compareRestaurants);
    return _ResponsiveList(children: [
      if (widget.onBack != null)
        Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: widget.onBack, icon: const Icon(Icons.arrow_back), label: const Text('رجوع للاكتشاف'))),
      Text('الأكلات والمطاعم', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text('ابحث باسم الأكلة أو المطعم، وحدد مدينة أو استخدم موقعك لترتيب الأماكن الفعلية حسب المسافة.',
          style: TextStyle(color: kMuted, height: 1.5)),
      const SizedBox(height: 14),
      TextField(
        controller: _searchController,
        decoration: InputDecoration(hintText: 'شنو تشتهي؟ كباب، بيتزا، دولمة…', prefixIcon: Icon(Icons.search, color: kDarkGold),
          suffixIcon: _query.isEmpty ? null : IconButton(icon: const Icon(Icons.close), tooltip: 'مسح البحث', onPressed: () => setState(() { _searchController.clear(); _query = ''; dishQuery.value = ''; }))),
        onChanged: (v) => setState(() { _query = v; dishQuery.value = v; }),
      ),
      const SizedBox(height: 10),
      if (widget.onCityChanged != null) CitySelector(city: widget.city, onChanged: widget.onCityChanged!),
      if (userLat == null || userLng == null) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(icon: const Icon(Icons.my_location_outlined), label: const Text('حدد الموقع لتفعيل فلتر المسافة'),
          onPressed: () async {
            final ok = await requestUserLocation();
            if (!mounted || !context.mounted) return;
            if (!ok) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الموقع غير متاح؛ اختار المدينة يدوياً.'))); return; }
            setState(() {});
          }),
      ],
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final km in [1.0, 3.0, 5.0, 10.0])
          ChoiceChip(label: Text('أقل من ${km.toInt()} كم', style: TextStyle(color: _maxKm == km ? Colors.black : kInk)),
            selected: _maxKm == km,
            onSelected: userLat == null || userLng == null ? null : (_) => setState(() => _maxKm = _maxKm == km ? null : km)),
        FilterChip(label: const Text('مفتوح الآن'), selected: _openNow, onSelected: (v) => setState(() => _openNow = v)),
        FilterChip(label: const Text('مناسب للعوائل'), selected: _family, onSelected: (v) => setState(() => _family = v)),
        FilterChip(label: const Text('مناسب للمجموعات'), selected: _groups, onSelected: (v) => setState(() => _groups = v)),
        FilterChip(label: const Text('مواقف سيارات'), selected: _parking, onSelected: (v) => setState(() => _parking = v)),
        FilterChip(label: const Text('مناسب للأطفال'), selected: _kids, onSelected: (v) => setState(() => _kids = v)),
        FilterChip(label: const Text('جلسات خارجية'), selected: _outdoor, onSelected: (v) => setState(() => _outdoor = v)),
      ]),
      const SizedBox(height: 16),
      Text('${results.length} نتيجة', style: TextStyle(color: kInk, fontWeight: FontWeight.w600)),
      if (results.any((r) => r.isDemo)) Text('نتائج «مثال للعرض» بيانات تجريبية وليست مطاعم فعلية.', style: TextStyle(color: kMuted, fontSize: 13)),
      const SizedBox(height: 8),
      if (results.isEmpty) _EmptyDiscovery(icon: Icons.search_off, title: 'ما لقينا مطعم يطابق بحثك',
        message: 'جرّب كلمة ثانية أو امسح الفلاتر. الأماكن الحقيقية تظهر عندما توافق الإدارة على نشرها.',
        onAction: () { _clearFilters(); widget.onCityChanged?.call(null); }, actionLabel: 'مسح الفلاتر وعرض الكل'),
      for (final r in results) RestaurantCard(restaurant: r, isFavorite: widget.favRestaurants.contains(r.id),
        onToggleFavorite: () => widget.onToggleRestaurant(r.id)),
    ]);
  }
}

// ---------- العروض ----------
class OffersPage extends StatelessWidget {
  const OffersPage({super.key, required this.favRestaurants, required this.onToggleRestaurant});
  final Set<String> favRestaurants;
  final void Function(String id) onToggleRestaurant;

  @override
  Widget build(BuildContext context) {
    final featured = visibleRestaurants.where((r) => r.featured && !r.isDemo && !r.isExpired).toList();
    return _ResponsiveList(children: [
        const Text('العروض', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('خصومات وعروض المطاعم والإعلانات المميزة.',
            style: TextStyle(color: kMuted)),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const NotificationsPage())),
          icon: const Icon(Icons.notifications_outlined),
          label: const Text('إشعارات العروض القريبة منك'),
          style: OutlinedButton.styleFrom(foregroundColor: kDarkGold, side: BorderSide(color: kGold)),
        ),
        const SizedBox(height: 16),
        if (featured.isEmpty)
          const _EmptyDiscovery(icon: Icons.local_offer_outlined, title: 'بعد ماكو عروض منشورة', message: 'أول عرض فعلي توافق عليه الإدارة راح يظهر هنا.'),
        for (final r in featured)
          RestaurantCard(
            restaurant: r,
            isFavorite: favRestaurants.contains(r.id),
            onToggleFavorite: () => onToggleRestaurant(r.id),
          ),
      ],
    );
  }
}
