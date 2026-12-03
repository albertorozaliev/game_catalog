import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:game_catalog/data/demo_data.dart';
import 'package:game_catalog/models/developer.dart';
import 'package:game_catalog/models/game.dart';
import 'package:game_catalog/models/genre.dart';
import 'package:game_catalog/models/player.dart';
import 'package:game_catalog/models/publisher.dart';
import 'package:game_catalog/repositories/catalog_repository.dart';
import 'package:game_catalog/state/catalog_provider.dart';

Future<CatalogProvider> loaded() async {
  final provider = CatalogProvider();
  while (!provider.ready) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  return provider;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('все модели читают null и отсутствующие поля', () {
    expect(
      Game.fromJson({
        'id': '7',
        'developerIds': [1, null, '2', 'bad'],
      }).developerIds,
      [1, 2],
    );
    expect(Developer.fromJson({'website': null}).website, '');
    expect(Genre.fromJson({}).name, '');
    expect(Publisher.fromJson({'developerIds': null}).developerIds, isEmpty);
    expect(Player.fromJson({'profile': null}).profile.country, '');
    expect(
      PlayerProfile.fromJson({'registrationDate': null}).registrationDate,
      DateTime(2000),
    );
    final player = DemoData.players().first;
    expect(Player.fromJson(player.toJson()).profile.playerId, player.id);
  });
  test('демонстрационные данные связаны и имеют нужный объём', () {
    expect(DemoData.games().length, greaterThanOrEqualTo(25));
    expect(DemoData.developers().length, greaterThanOrEqualTo(10));
    expect(DemoData.genres().length, greaterThanOrEqualTo(8));
    expect(DemoData.publishers().length, greaterThanOrEqualTo(6));
    expect(DemoData.players().length, greaterThanOrEqualTo(10));
    final publisherIds = DemoData.publishers().map((p) => p.id).toSet();
    final developerIds = DemoData.developers().map((d) => d.id).toSet();
    final genreIds = DemoData.genres().map((g) => g.id).toSet();
    for (final game in DemoData.games()) {
      expect(publisherIds.contains(game.publisherId), isTrue);
      expect(developerIds.containsAll(game.developerIds), isTrue);
      expect(genreIds.containsAll(game.genreIds), isTrue);
    }
  });
  test('репозиторий создаёт, изменяет и удаляет записи', () {
    final repository = CatalogRepository<Genre>([]);
    expect(repository.nextId(), 1);
    repository.put(Genre(id: 1, name: 'RPG', description: 'Ролевые игры'));
    repository.put(Genre(id: 1, name: 'Action', description: 'Экшен'));
    expect(repository.getAll(), hasLength(1));
    expect(repository.getById(1)?.name, 'Action');
    repository.remove(1);
    expect(repository.getAll(), isEmpty);
  });
  test('сохранение, уникальность, связи, удаление и восстановление', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await loaded();
    expect(store.games.getAll(), hasLength(25));
    final original = store.games.getById(1)!;
    expect(store.skuExists(original.sku, null), isTrue);
    expect(store.skuExists(original.sku.toUpperCase(), original.id), isFalse);
    expect(store.emailExists(' PLAYER1@EXAMPLE.COM ', null), isTrue);
    expect(
      await store.delete(CatalogKind.publishers, original.publisherId),
      contains('игр'),
    );
    expect(
      await store.delete(CatalogKind.developers, original.developerId),
      isNotNull,
    );
    expect(
      await store.delete(CatalogKind.genres, original.genreIds.first),
      isNotNull,
    );
    final updated = original.copyWith(title: 'Новое название');
    expect(await store.put(CatalogKind.games, updated), isEmpty);
    final reloaded = await loaded();
    expect(reloaded.games.getById(1)?.title, 'Новое название');
    expect(await reloaded.delete(CatalogKind.games, 1), isNull);
    expect(reloaded.games.getById(1)?.deletedAt, isNotNull);
    expect(await reloaded.restore(CatalogKind.games, 1), isNull);
    expect(reloaded.games.getById(1)?.deletedAt, isNull);
    expect(
      await reloaded.delete(CatalogKind.games, 1, permanent: true),
      isNull,
    );
    expect(reloaded.games.getById(1), isNull);
    expect((await loaded()).games.getById(1), isNull);
  });
  test('создание и редактирование всех пяти сущностей сохраняется', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await loaded();
    final developer = Developer(
      id: 11,
      name: 'Новая студия',
      country: 'Россия',
      foundedYear: 2020,
      website: 'https://studio.example.com',
      description: 'Разработка стратегий',
    );
    final genre = Genre(
      id: 9,
      name: 'Головоломка',
      description: 'Игры на логику',
    );
    final publisher = Publisher(
      id: 7,
      name: 'Новый издатель',
      country: 'Россия',
      foundedYear: 2021,
      email: 'publisher@example.com',
      website: 'https://publisher.example.com',
      developerIds: [11],
    );
    final game = Game(
      id: 26,
      title: 'Новая игра',
      genre: 'Головоломка',
      platform: 'PC',
      releaseYear: 2025,
      developerId: 11,
      price: 0,
      rating: 8,
      sku: 'NEW-26',
      description: 'Логическая игра',
      publisherId: 7,
      developerIds: [11],
      genreIds: [9],
      copiesTotal: 10,
      copiesAvailable: 8,
    );
    final player = Player(
      id: 11,
      fullName: 'Новый игрок',
      username: 'newplayer',
      email: 'newplayer@example.com',
      profile: PlayerProfile(
        id: 11,
        playerId: 11,
        country: 'Россия',
        favoritePlatform: 'PC',
        registrationDate: DateTime(2025, 1, 1),
        bio: 'Любит головоломки',
      ),
    );
    expect(await store.put(CatalogKind.developers, developer), isEmpty);
    expect(await store.put(CatalogKind.genres, genre), isEmpty);
    expect(await store.put(CatalogKind.publishers, publisher), isEmpty);
    expect(await store.put(CatalogKind.games, game), isEmpty);
    expect(await store.put(CatalogKind.players, player), isEmpty);
    expect(
      await store.put(
        CatalogKind.developers,
        developer.copyWith(description: 'Новая версия'),
      ),
      isEmpty,
    );
    expect(
      await store.put(
        CatalogKind.genres,
        Genre(id: 9, name: 'Головоломка', description: 'Обновлено'),
      ),
      isEmpty,
    );
    expect(
      await store.put(
        CatalogKind.publishers,
        Publisher(
          id: 7,
          name: 'Новый издатель',
          country: 'Россия',
          foundedYear: 2021,
          email: 'publisher@example.com',
          website: 'https://publisher.example.com',
          developerIds: [11],
        ),
      ),
      isEmpty,
    );
    expect(
      await store.put(CatalogKind.games, game.copyWith(copiesAvailable: 7)),
      isEmpty,
    );
    expect(
      await store.put(
        CatalogKind.players,
        Player(
          id: 11,
          fullName: 'Новый игрок',
          username: 'newplayer',
          email: 'newplayer@example.com',
          profile: PlayerProfile(
            id: 11,
            playerId: 11,
            country: 'Россия',
            favoritePlatform: 'PS5',
            registrationDate: DateTime(2025, 1, 1),
            bio: 'Любит игры',
          ),
        ),
      ),
      isEmpty,
    );
    final restored = await loaded();
    expect(restored.developers.getById(11)?.description, 'Новая версия');
    expect(restored.genres.getById(9)?.description, 'Обновлено');
    expect(restored.publishers.getById(7)?.developerIds, [11]);
    expect(restored.games.getById(26)?.copiesAvailable, 7);
    expect(restored.players.getById(11)?.profile.favoritePlatform, 'PS5');
    expect(await restored.delete(CatalogKind.games, 26), isNull);
    expect(restored.games.getById(26)?.deletedAt, isNotNull);
    expect(await restored.restore(CatalogKind.games, 26), isNull);
    expect(
      await restored.delete(CatalogKind.games, 26, permanent: true),
      isNull,
    );
    for (final (kind, id) in [
      (CatalogKind.players, 11),
      (CatalogKind.genres, 9),
      (CatalogKind.publishers, 7),
      (CatalogKind.developers, 11),
    ]) {
      expect(await restored.delete(kind, id), isNull);
      expect(recordDeletedAt(restored.byId(kind, id)!), isNotNull);
      expect(await restored.restore(kind, id), isNull);
      expect(await restored.delete(kind, id, permanent: true), isNull);
    }
  });
  test('старый и повреждённый формат не мешает запуску', () async {
    SharedPreferences.setMockInitialValues({
      'games_v2': '{invalid json',
      'developers_v1': '[{"id":1}]',
    });
    final store = await loaded();
    expect(store.ready, isTrue);
    expect(store.games.getAll(), hasLength(25));
    expect(store.notice, isNotNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('developers_v1'), isNotNull);
  });
}
