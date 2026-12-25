import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wain_nrouh/guest_favorites_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('guest favorites persist separately by kind across store instances', () async {
    final store = GuestFavoritesStore();
    expect(await store.save({'restaurant-1'}, evening: false), isTrue);
    expect(await store.save({'evening-1'}, evening: true), isTrue);
    final loaded = await GuestFavoritesStore().load();
    expect(loaded['restaurants'], {'restaurant-1'});
    expect(loaded['evenings'], {'evening-1'});
    expect(await store.save({}, evening: false), isTrue);
    expect((await GuestFavoritesStore().load())['restaurants'], isEmpty);
    expect((await GuestFavoritesStore().load())['evenings'], {'evening-1'});
  });

  test('guest storage is intentionally independent from account-specific IDs', () async {
    SharedPreferences.setMockInitialValues({
      GuestFavoritesStore.restaurantsKey: ['guest-only'],
      'wain.favorites.account.user-a': ['do-not-show'],
    });
    final loaded = await GuestFavoritesStore().load();
    expect(loaded['restaurants'], {'guest-only'});
    expect(loaded['evenings'], isEmpty);
  });
}
