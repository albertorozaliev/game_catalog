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
}

String recordId(Object record) => switch (record) {
  Game value => value.id,
  Developer value => value.id,
  Genre value => value.id,
  Publisher value => value.id,
  Player value => value.id,
  _ => '',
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
