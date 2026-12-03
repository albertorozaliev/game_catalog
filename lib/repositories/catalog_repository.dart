import '../models/developer.dart';
import '../models/game.dart';
import '../models/genre.dart';
import '../models/player.dart';
import '../models/publisher.dart';

enum CatalogKind { games, developers, genres, publishers, players }

extension CatalogKindInfo on CatalogKind {
  String get label => switch (this) {
    CatalogKind.games => 'Игры',
    CatalogKind.developers => 'Разработчики',
    CatalogKind.genres => 'Жанры',
    CatalogKind.publishers => 'Издатели',
    CatalogKind.players => 'Игроки',
  };
  String get singular => switch (this) {
    CatalogKind.games => 'Игра',
    CatalogKind.developers => 'Разработчик',
    CatalogKind.genres => 'Жанр',
    CatalogKind.publishers => 'Издатель',
    CatalogKind.players => 'Игрок',
  };
  String get path => name;
  String get storageKey => '${name}_v2';
}

int recordId(Object record) => switch (record) {
  Game value => value.id,
  Developer value => value.id,
  Genre value => value.id,
  Publisher value => value.id,
  Player value => value.id,
  _ => 0,
};
String recordTitle(Object record) => switch (record) {
  Game value => value.title,
  Developer value => value.name,
  Genre value => value.name,
  Publisher value => value.name,
  Player value => value.fullName,
  _ => '',
};
DateTime? recordDeletedAt(Object record) => switch (record) {
  Game value => value.deletedAt,
  Developer value => value.deletedAt,
  Genre value => value.deletedAt,
  Publisher value => value.deletedAt,
  Player value => value.deletedAt,
  _ => null,
};
Map<String, dynamic> recordJson(Object record) => switch (record) {
  Game value => value.toJson(),
  Developer value => value.toJson(),
  Genre value => value.toJson(),
  Publisher value => value.toJson(),
  Player value => value.toJson(),
  _ => <String, dynamic>{},
};
Object decodeRecord(CatalogKind kind, Map<String, dynamic> json) =>
    switch (kind) {
      CatalogKind.games => Game.fromJson(json),
      CatalogKind.developers => Developer.fromJson(json),
      CatalogKind.genres => Genre.fromJson(json),
      CatalogKind.publishers => Publisher.fromJson(json),
      CatalogKind.players => Player.fromJson(json),
    };

class CatalogRepository<T extends Object> {
  final List<T> _items;
  CatalogRepository(Iterable<T> initial) : _items = List<T>.of(initial);
  List<T> getAll() => List<T>.unmodifiable(_items);
  T? getById(int id) {
    for (final item in _items) {
      if (recordId(item) == id) return item;
    }
    return null;
  }

  int nextId() =>
      _items.fold<int>(
        0,
        (max, item) => recordId(item) > max ? recordId(item) : max,
      ) +
      1;
  void replaceAll(Iterable<T> values) {
    _items
      ..clear()
      ..addAll(values);
  }

  void put(T value) {
    final index = _items.indexWhere(
      (item) => recordId(item) == recordId(value),
    );
    if (index < 0) {
      _items.add(value);
    } else {
      _items[index] = value;
    }
  }

  void remove(int id) => _items.removeWhere((item) => recordId(item) == id);
}
