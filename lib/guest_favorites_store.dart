import 'package:shared_preferences/shared_preferences.dart';

/// Guest favorites belong to this device; no anonymous Firebase account is
/// created, and no guest list is silently merged into a signed-in account.
class GuestFavoritesStore {
  static const restaurantsKey = 'wain.favorites.guest.restaurants.v1';
  static const eveningsKey = 'wain.favorites.guest.evenings.v1';

  Future<Map<String, Set<String>>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'restaurants': (prefs.getStringList(restaurantsKey) ?? []).toSet(),
      'evenings': (prefs.getStringList(eveningsKey) ?? []).toSet(),
    };
  }

  Future<bool> save(Set<String> ids, {required bool evening}) async {
    final prefs = await SharedPreferences.getInstance();
    final list = ids.toList()..sort();
    return prefs.setStringList(evening ? eveningsKey : restaurantsKey, list);
  }
}
