import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'logo_data.dart';

/// «وين نروح» — دليل مطاعم وأماكن وأمسيات.
/// النسخة الأساسية: بيانات تجريبية موسومة بوضوح، تُستبدل لاحقًا ببيانات حقيقية
/// من لوحة إدارة / قاعدة بيانات.
void main() => runApp(const WainNrouhApp());

const Color kDarkGold = Color(0xFF8A6D1F);
const Color kGold = Color(0xFFB8860B);
const Color kLightGold = Color(0xFFF5ECD2);
const Color kInk = Color(0xFF111111);

class WainNrouhApp extends StatelessWidget {
  const WainNrouhApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'وين نروح',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kDarkGold,
          primary: kDarkGold,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: kInk,
        ),
        textTheme: const TextTheme(
          headlineMedium:
              TextStyle(color: kInk, fontWeight: FontWeight.bold),
          titleLarge: TextStyle(color: kInk, fontWeight: FontWeight.bold),
          titleMedium:
              TextStyle(color: kInk, fontWeight: FontWeight.w600),
          bodyMedium: TextStyle(color: kInk, height: 1.5),
          bodySmall: TextStyle(color: Color(0xFF444444), height: 1.4),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: kInk,
          elevation: 0,
          centerTitle: true,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: Colors.white,
          selectedColor: kLightGold,
          side: const BorderSide(color: kGold),
          labelStyle: const TextStyle(color: kInk),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFFAF7EE),
          hintStyle: const TextStyle(color: Color(0xFF777777)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: kGold),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFD9C58A)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: kDarkGold, width: 2),
          ),
        ),
      ),
      home: const HomeShell(),
    );
  }
}

// ---------------------------------------------------------------------------
// البيانات التجريبية (أمثلة للعرض فقط — ليست مطاعم حقيقية)
// ---------------------------------------------------------------------------

class MenuItem {
  const MenuItem(this.name, this.price);
  final String name;
  final String price;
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
  });

  final String id;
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
  });

  final String id;
  final String title;
  final String place;
  final String dateLabel;
  final String timeLabel;
  final String type;
  final String description;
}

const List<Restaurant> demoRestaurants = [
  Restaurant(
    id: 'r1',
    name: 'مطعم المثال العراقي',
    cuisine: 'عراقي',
    area: 'وسط المدينة (مثال)',
    description: 'مثال للعرض: مشويات ودولمة وبرياني بأجواء عائلية.',
    priceLevel: 'متوسطة',
    hasDelivery: true,
    familyFriendly: true,
    hours: 'يوميًا 11:00 – 23:00',
    phone: '0000 0000000',
    menu: [
      MenuItem('مشويات مشكلة (مثال)', '—'),
      MenuItem('دولمة (مثال)', '—'),
      MenuItem('تشريب لحم (مثال)', '—'),
    ],
    tags: ['عراقي', 'عائلي', 'توصيل'],
  ),
  Restaurant(
    id: 'r2',
    name: 'مطعم المثال الشرقي',
    cuisine: 'شرقي',
    area: 'الحي التجاري (مثال)',
    description: 'مثال للعرض: مقبلات ومشاوي وحلويات شرقية.',
    priceLevel: 'متوسطة',
    hasDelivery: false,
    familyFriendly: true,
    hours: 'يوميًا 12:00 – 22:00',
    phone: '0000 0000000',
    menu: [
      MenuItem('مقبلات مشكلة (مثال)', '—'),
      MenuItem('كباب حلبي (مثال)', '—'),
      MenuItem('كنافة (مثال)', '—'),
    ],
    tags: ['شرقي', 'عائلي'],
  ),
  Restaurant(
    id: 'r3',
    name: 'كافيه المثال الذهبي',
    cuisine: 'كافيه',
    area: 'قرب النهر (مثال)',
    description: 'مثال للعرض: قهوة وحلويات وقعدة هادئة.',
    priceLevel: 'مناسبة',
    hasDelivery: true,
    familyFriendly: false,
    hours: 'يوميًا 08:00 – 22:00',
    phone: '0000 0000000',
    menu: [
      MenuItem('قهوة عربية (مثال)', '—'),
      MenuItem('كيك اليوم (مثال)', '—'),
    ],
    tags: ['كافيه', 'توصيل', 'هادئ'],
  ),
  Restaurant(
    id: 'r4',
    name: 'مطعم مثال العائلة',
    cuisine: 'عالمي',
    area: 'الحي السكني (مثال)',
    description: 'مثال للعرض: أطباق عالمية وخيارات للأطفال.',
    priceLevel: 'مناسبة',
    hasDelivery: true,
    familyFriendly: true,
    hours: 'يوميًا 10:00 – 22:00',
    phone: '0000 0000000',
    menu: [
      MenuItem('برغر (مثال)', '—'),
      MenuItem('باستا (مثال)', '—'),
      MenuItem('وجبة أطفال (مثال)', '—'),
    ],
    tags: ['عائلي', 'توصيل'],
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
  ),
  Evening(
    id: 'e2',
    title: 'ليلة حلويات وقهوة (مثال للعرض)',
    place: 'كافيه المثال الذهبي',
    dateLabel: 'السبت القادم',
    timeLabel: '17:00 – 20:00',
    type: 'كافيه',
    description: 'مثال: تذوّق حلويات جديدة مع قهوة عربية.',
  ),
  Evening(
    id: 'e3',
    title: 'عشاء عائلي خاص (مثال للعرض)',
    place: 'مطعم مثال العائلة',
    dateLabel: 'الأحد القادم',
    timeLabel: '18:00 – 21:00',
    type: 'عائلي',
    description: 'مثال: قائمة عائلية بسعر خاص للأطفال.',
  ),
];

// ---------------------------------------------------------------------------
// الهيكل الرئيسي والتنقل
// ---------------------------------------------------------------------------

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final Set<String> _favRestaurants = {};
  final Set<String> _favEvenings = {};

  void _toggleRestaurant(String id) => setState(() {
        _favRestaurants.contains(id)
            ? _favRestaurants.remove(id)
            : _favRestaurants.add(id);
      });

  void _toggleEvening(String id) => setState(() {
        _favEvenings.contains(id)
            ? _favEvenings.remove(id)
            : _favEvenings.add(id);
      });

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        onOpenRestaurants: () => setState(() => _tab = 1),
        onOpenEvenings: () => setState(() => _tab = 2),
        favRestaurants: _favRestaurants,
        onToggleRestaurant: _toggleRestaurant,
      ),
      RestaurantsPage(
        favRestaurants: _favRestaurants,
        onToggleRestaurant: _toggleRestaurant,
      ),
      EveningsPage(
        favEvenings: _favEvenings,
        onToggleEvening: _toggleEvening,
      ),
      FavoritesPage(
        favRestaurants: _favRestaurants,
        favEvenings: _favEvenings,
        onToggleRestaurant: _toggleRestaurant,
        onToggleEvening: _toggleEvening,
      ),
      const AccountPage(),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        backgroundColor: Colors.white,
        indicatorColor: kLightGold,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
          NavigationDestination(
              icon: Icon(Icons.restaurant_outlined), label: 'وين ناكل'),
          NavigationDestination(
              icon: Icon(Icons.nightlife_outlined), label: 'الأمسيات'),
          NavigationDestination(
              icon: Icon(Icons.favorite_border), label: 'المفضلة'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'حسابي'),
        ],
      ),
    );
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
      child: const Text('مثال للعرض',
          style: TextStyle(fontSize: 11, color: kDarkGold)),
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

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onOpenRestaurants,
    required this.onOpenEvenings,
    required this.favRestaurants,
    required this.onToggleRestaurant,
  });

  final VoidCallback onOpenRestaurants;
  final VoidCallback onOpenEvenings;
  final Set<String> favRestaurants;
  final ValueChanged<String> onToggleRestaurant;

  Future<void> _pickForMe(BuildContext context) async {
    final moods = ['عراقي', 'شرقي', 'كافيه', 'عائلي', 'توصيل'];
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('شنو مزاجك اليوم؟'),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in moods)
              ActionChip(
                label: Text(m),
                onPressed: () => Navigator.pop(ctx, m),
              ),
            ActionChip(
              label: const Text('أي شي'),
              onPressed: () => Navigator.pop(ctx, ''),
            ),
          ],
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    final pool = demoRestaurants
        .where((r) =>
            chosen.isEmpty ||
            r.cuisine == chosen ||
            r.tags.contains(chosen))
        .toList();
    if (pool.isEmpty) return;
    final pick = pool[Random().nextInt(pool.length)];
    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RestaurantDetailPage(
          restaurant: pick,
          isFavorite: favRestaurants.contains(pick.id),
          onToggleFavorite: () => onToggleRestaurant(pick.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(child: Logo(size: 140)),
        const SizedBox(height: 8),
        const Center(
          child: Text('وين نروح؟',
              style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: kInk)),
        ),
        const Center(
          child: Text('مطاعم وأماكن وأمسيات… بدون حيرة',
              style: TextStyle(color: Color(0xFF555555))),
        ),
        const SizedBox(height: 20),
        TextField(
          decoration: const InputDecoration(
            hintText: 'ابحث عن مطعم أو أكلة أو منطقة…',
            prefixIcon: Icon(Icons.search, color: kDarkGold),
          ),
          onSubmitted: (_) => onOpenRestaurants(),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _BigCard(
                icon: Icons.restaurant,
                title: 'وين ناكل؟',
                subtitle: 'مطاعم وكافيهات',
                onTap: onOpenRestaurants,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BigCard(
                icon: Icons.explore,
                title: 'وين نروح؟',
                subtitle: 'أماكن وأمسيات',
                onTap: onOpenEvenings,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: kDarkGold,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: () => _pickForMe(context),
          icon: const Icon(Icons.casino_outlined),
          label: const Text('اختار لي', style: TextStyle(fontSize: 18)),
        ),
        const SizedBox(height: 28),
        const Text('مطاعم مقترحة',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('البيانات الحالية أمثلة للعرض فقط، وستُستبدل بمطاعم حقيقية.',
            style: TextStyle(color: Color(0xFF666666), fontSize: 13)),
        const SizedBox(height: 12),
        for (final r in demoRestaurants.take(3))
          RestaurantCard(
            restaurant: r,
            isFavorite: favRestaurants.contains(r.id),
            onToggleFavorite: () => onToggleRestaurant(r.id),
          ),
        const SizedBox(height: 16),
        const Text('أمسيات قريبة',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        for (final e in demoEvenings.take(2))
          EveningCard(evening: e, isFavorite: false, onToggleFavorite: () {}),
      ],
    );
  }
}

class _BigCard extends StatelessWidget {
  const _BigCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: kLightGold,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kGold),
        ),
        child: Column(
          children: [
            Icon(icon, size: 40, color: kDarkGold),
            const SizedBox(height: 10),
            Text(title,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: kInk)),
            Text(subtitle,
                style: const TextStyle(color: Color(0xFF555555))),
          ],
        ),
      ),
    );
  }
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
  String _query = '';
  String _filter = 'الكل';
  static const _filters = ['الكل', 'عراقي', 'شرقي', 'كافيه', 'عائلي', 'توصيل'];

  @override
  Widget build(BuildContext context) {
    final results = demoRestaurants.where((r) {
      final matchesFilter = _filter == 'الكل' ||
          r.cuisine == _filter ||
          r.tags.contains(_filter);
      final q = _query.trim();
      final matchesQuery = q.isEmpty ||
          r.name.contains(q) ||
          r.cuisine.contains(q) ||
          r.area.contains(q) ||
          r.description.contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('وين ناكل؟',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const Text('كل المطاعم المعروضة حاليًا أمثلة للعرض فقط.',
            style: TextStyle(color: Color(0xFF666666))),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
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
                label: Text(f),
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

class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  final Restaurant restaurant;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE3D5A8)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const CircleAvatar(
          backgroundColor: kLightGold,
          child: Icon(Icons.restaurant, color: kDarkGold),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(r.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: kInk)),
            ),
            const DemoBadge(),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${r.cuisine} • ${r.area}\nالأسعار: ${r.priceLevel} • '
            '${r.hasDelivery ? 'بيه توصيل' : 'بدون توصيل'}',
            style: const TextStyle(color: Color(0xFF444444), height: 1.5),
          ),
        ),
        trailing: IconButton(
          icon: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            color: kDarkGold,
          ),
          onPressed: onToggleFavorite,
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RestaurantDetailPage(
              restaurant: r,
              isFavorite: isFavorite,
              onToggleFavorite: onToggleFavorite,
            ),
          ),
        ),
      ),
    );
  }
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
              const SizedBox(width: 8),
              const DemoBadge(),
            ],
          ),
          const SizedBox(height: 8),
          Text(r.description, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          _InfoRow(Icons.restaurant_menu, 'نوع الأكل', r.cuisine),
          _InfoRow(Icons.place_outlined, 'الموقع', r.area),
          _InfoRow(Icons.payments_outlined, 'مستوى الأسعار', r.priceLevel),
          _InfoRow(Icons.delivery_dining_outlined, 'التوصيل',
              r.hasDelivery ? 'متوفر' : 'غير متوفر'),
          _InfoRow(Icons.family_restroom_outlined, 'عائلي',
              r.familyFriendly ? 'مناسب للعائلات' : 'قعدة هادئة'),
          _InfoRow(Icons.schedule_outlined, 'أوقات الدوام', r.hours),
          _InfoRow(Icons.phone_outlined, 'التواصل', r.phone),
          const SizedBox(height: 20),
          const Text('من المنيو',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final item in r.menu)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.name),
              trailing: Text(item.price,
                  style: const TextStyle(color: kDarkGold)),
            ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: kDarkGold,
                      foregroundColor: Colors.white),
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'هذا مثال للعرض — التواصل الحقيقي يُفعَّل مع بيانات المطعم الفعلية.')),
                  ),
                  icon: const Icon(Icons.phone_outlined),
                  label: const Text('اتصال / حجز'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: kDarkGold,
                    side: const BorderSide(color: kGold)),
                onPressed: _toggle,
                icon: Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border),
                label: const Text('المفضلة'),
              ),
            ],
          ),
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
  });

  final Set<String> favEvenings;
  final ValueChanged<String> onToggleEvening;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('أمسيات وفعاليات',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const Text('كل الأمسيات المعروضة حاليًا أمثلة للعرض فقط.',
            style: TextStyle(color: Color(0xFF666666))),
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
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE3D5A8)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const CircleAvatar(
          backgroundColor: kLightGold,
          child: Icon(Icons.nightlife, color: kDarkGold),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(e.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: kInk)),
            ),
            const DemoBadge(),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${e.place} • ${e.type}\n${e.dateLabel} • ${e.timeLabel}\n${e.description}',
            style: const TextStyle(color: Color(0xFF444444), height: 1.5),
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
        demoRestaurants.where((r) => favRestaurants.contains(r.id)).toList();
    final evenings =
        demoEvenings.where((e) => favEvenings.contains(e.id)).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('المفضلة',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const Text('تنحفظ هنا خلال جلستك الحالية.',
            style: TextStyle(color: Color(0xFF666666))),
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
  final _codeController = TextEditingController();
  bool _codeSent = false;
  String? _signedInPhone;
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  String get _normalizedPhone {
    var phone = _phoneController.text.replaceAll(RegExp(r'[^0-9+]'), '');
    if (phone.startsWith('+964')) phone = '0${phone.substring(4)}';
    if (phone.startsWith('964')) phone = '0${phone.substring(3)}';
    return phone;
  }

  void _sendCode() {
    final phone = _normalizedPhone;
    if (!RegExp(r'^07[0-9]{9}$').hasMatch(phone)) {
      setState(() => _error = 'دخلي رقم موبايل عراقي صحيح يبدي بـ 07');
      return;
    }
    setState(() {
      _error = null;
      _codeSent = true;
    });
  }

  void _verifyCode() {
    // نسخة تجريبية للواجهة فقط؛ الربط الحقيقي يكون لاحقاً بخدمة OTP.
    if (_codeController.text.trim() != '123456') {
      setState(() => _error = 'رمز التحقق التجريبي هو 123456');
      return;
    }
    setState(() {
      _error = null;
      _signedInPhone = _normalizedPhone;
    });
  }

  void _signOut() => setState(() {
        _signedInPhone = null;
        _codeSent = false;
        _codeController.clear();
      });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(child: Logo(size: 96)),
        const SizedBox(height: 16),
        Text(
          _signedInPhone == null ? 'أهلاً بيج كضيفة' : 'أهلاً بيج',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          _signedInPhone == null
              ? 'تكدرين تتصفحين المطاعم والأمسيات بدون حساب. التسجيل اختياري حتى تحفظين مفضلتج وتوصلك العروض.'
              : 'مسجلة دخول برقم $_signedInPhone',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
        const SizedBox(height: 24),
        if (_signedInPhone != null) ...[
          const Card(
            child: ListTile(
              leading: Icon(Icons.verified_outlined, color: kDarkGold),
              title: Text('حسابج مفعّل'),
              subtitle: Text('المفضلة والعروض راح ترتبط بحسابج من نربط قاعدة البيانات.'),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
            label: const Text('تسجيل الخروج'),
          ),
        ] else ...[
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'رقم الموبايل',
              hintText: '07xxxxxxxxx',
              prefixIcon: Icon(Icons.phone_android_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          if (_codeSent) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'رمز التحقق',
                hintText: '123456',
                helperText: 'هاي نسخة تجريبية، والرمز للتجربة 123456',
                prefixIcon: Icon(Icons.sms_outlined),
                border: OutlineInputBorder(),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _codeSent ? _verifyCode : _sendCode,
            icon: Icon(_codeSent ? Icons.check : Icons.sms_outlined),
            label: Text(_codeSent ? 'تأكيد الرمز والدخول' : 'إرسال رمز التحقق'),
            style: FilledButton.styleFrom(
              backgroundColor: kDarkGold,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
          if (_codeSent)
            TextButton(
              onPressed: () => setState(() {
                _codeSent = false;
                _codeController.clear();
                _error = null;
              }),
              child: const Text('تغيير رقم الموبايل'),
            ),
          const SizedBox(height: 12),
          const Text(
            'ما راح نطلب تسجيل حتى تتصفحين. الحساب بس للمفضلة والحجز والتقييم والعروض.',
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
