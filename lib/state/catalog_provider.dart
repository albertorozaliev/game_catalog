import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/demo_data.dart';
import '../models/developer.dart';
import '../models/game.dart';
import '../models/genre.dart';
import '../models/json_helpers.dart';
import '../models/player.dart';
import '../models/publisher.dart';
import '../repositories/catalog_repository.dart';

class CatalogProvider extends ChangeNotifier {
  late final CatalogRepository<Game> games;
  late final CatalogRepository<Developer> developers;
  late final CatalogRepository<Genre> genres;
  late final CatalogRepository<Publisher> publishers;
  late final CatalogRepository<Player> players;
  bool ready = false;
  String? notice;
  CatalogProvider() {
    games = CatalogRepository(DemoData.games());
    developers = CatalogRepository(DemoData.developers());
    genres = CatalogRepository(DemoData.genres());
    publishers = CatalogRepository(DemoData.publishers());
    players = CatalogRepository(DemoData.players());
    initialize();
  }

  List<Object> all(CatalogKind kind) => switch (kind) {
    CatalogKind.games => games.getAll(),
    CatalogKind.developers => developers.getAll(),
    CatalogKind.genres => genres.getAll(),
    CatalogKind.publishers => publishers.getAll(),
    CatalogKind.players => players.getAll(),
  };
  List<Object> active(CatalogKind kind) =>
      all(kind).where((item) => recordDeletedAt(item) == null).toList();
  Object? byId(CatalogKind kind, int id) => switch (kind) {
    CatalogKind.games => games.getById(id),
    CatalogKind.developers => developers.getById(id),
    CatalogKind.genres => genres.getById(id),
    CatalogKind.publishers => publishers.getById(id),
    CatalogKind.players => players.getById(id),
  };
  int nextId(CatalogKind kind) => switch (kind) {
    CatalogKind.games => games.nextId(),
    CatalogKind.developers => developers.nextId(),
    CatalogKind.genres => genres.nextId(),
    CatalogKind.publishers => publishers.nextId(),
    CatalogKind.players => players.nextId(),
  };

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final kind in CatalogKind.values) {
        final raw = prefs.getString(kind.storageKey);
        if (raw == null) {
          if (prefs.containsKey('${kind.name}_v1')) {
            notice =
                'Формат данных обновлён. Старые записи раздела «${kind.label}» '
                'сохранены под прежним ключом; загружены демонстрационные данные.';
          }
          await _save(kind, prefs);
          continue;
        }
        try {
          final decoded = jsonDecode(raw);
          if (decoded is! List) throw const FormatException('Ожидался список');
          final records = <Object>[];
          for (final item in decoded) {
            if (item is! Map) continue;
            final record = decodeRecord(kind, jsonObject(item));
            if (recordId(record) > 0) records.add(record);
          }
          _replace(kind, records);
        } catch (_) {
          notice =
              'Данные раздела «${kind.label}» имеют несовместимый формат. '
              'Старая копия оставлена в хранилище; показаны демонстрационные данные.';
        }
      }
    } catch (_) {
      notice =
          'Локальное хранилище недоступно. Изменения могут не сохраниться.';
    }
    ready = true;
    notifyListeners();
  }

  void _replace(CatalogKind kind, List<Object> records) {
    switch (kind) {
      case CatalogKind.games:
        games.replaceAll(records.cast<Game>());
      case CatalogKind.developers:
        developers.replaceAll(records.cast<Developer>());
      case CatalogKind.genres:
        genres.replaceAll(records.cast<Genre>());
      case CatalogKind.publishers:
        publishers.replaceAll(records.cast<Publisher>());
      case CatalogKind.players:
        players.replaceAll(records.cast<Player>());
    }
  }

  void _put(CatalogKind kind, Object record) {
    switch (kind) {
      case CatalogKind.games:
        games.put(record as Game);
      case CatalogKind.developers:
        developers.put(record as Developer);
      case CatalogKind.genres:
        genres.put(record as Genre);
      case CatalogKind.publishers:
        publishers.put(record as Publisher);
      case CatalogKind.players:
        players.put(record as Player);
    }
  }

  void _remove(CatalogKind kind, int id) {
    switch (kind) {
      case CatalogKind.games:
        games.remove(id);
      case CatalogKind.developers:
        developers.remove(id);
      case CatalogKind.genres:
        genres.remove(id);
      case CatalogKind.publishers:
        publishers.remove(id);
      case CatalogKind.players:
        players.remove(id);
    }
  }

  Future<void> _save(CatalogKind kind, [SharedPreferences? supplied]) async {
    final prefs = supplied ?? await SharedPreferences.getInstance();
    final ok = await prefs.setString(
      kind.storageKey,
      jsonEncode(all(kind).map(recordJson).toList()),
    );
    if (!ok) throw StateError('Не удалось сохранить раздел «${kind.label}»');
  }

  bool skuExists(String sku, int? exceptId) =>
      active(CatalogKind.games).cast<Game>().any(
        (game) =>
            game.id != exceptId &&
            game.sku.trim().toLowerCase() == sku.trim().toLowerCase(),
      );
  bool emailExists(String email, int? exceptId) =>
      active(CatalogKind.players).cast<Player>().any(
        (player) =>
            player.id != exceptId &&
            player.email.trim().toLowerCase() == email.trim().toLowerCase(),
      );

  Map<String, String> validateRelations(CatalogKind kind, Object record) {
    final errors = <String, String>{};
    if (record is Game) {
      final publisher = publishers.getById(record.publisherId);
      if (publisher == null || publisher.deletedAt != null) {
        errors['publisherId'] = 'Выберите издателя';
      }
      if (record.developerIds.isEmpty ||
          record.developerIds.any(
            (id) =>
                developers.getById(id)?.deletedAt != null ||
                developers.getById(id) == null,
          )) {
        errors['developerIds'] = 'Выберите хотя бы одного разработчика';
      } else if (publisher != null &&
          record.developerIds.any(
            (id) => !publisher.developerIds.contains(id),
          )) {
        errors['developerIds'] = 'Выбраны разработчики вне списка издателя';
      }
      if (record.genreIds.isEmpty ||
          record.genreIds.any(
            (id) =>
                genres.getById(id)?.deletedAt != null ||
                genres.getById(id) == null,
          )) {
        errors['genreIds'] = 'Выберите хотя бы один жанр';
      }
      if (skuExists(record.sku, record.id)) {
        errors['sku'] = 'Игра с таким артикулом уже существует';
      }
    }
    if (record is Publisher) {
      if (record.developerIds.any(
        (id) =>
            developers.getById(id)?.deletedAt != null ||
            developers.getById(id) == null,
      )) {
        errors['developerIds'] = 'Выберите существующих разработчиков';
      }
      final used = games
          .getAll()
          .where((game) => game.publisherId == record.id)
          .expand((game) => game.developerIds)
          .toSet();
      if (!record.developerIds.toSet().containsAll(used)) {
        errors['developerIds'] =
            'Нельзя убрать разработчиков, связанных с играми издателя';
      }
    }
    if (record is Player && emailExists(record.email, record.id)) {
      errors['email'] = 'Игрок с такой электронной почтой уже существует';
    }
    return errors;
  }

  Future<Map<String, String>> put(CatalogKind kind, Object record) async {
    final errors = validateRelations(kind, record);
    if (errors.isNotEmpty) return errors;
    final previous = byId(kind, recordId(record));
    _put(kind, record);
    try {
      await _save(kind);
    } catch (_) {
      if (previous == null) {
        _remove(kind, recordId(record));
      } else {
        _put(kind, previous);
      }
      return {'_save': 'Не удалось сохранить данные. Повторите попытку.'};
    }
    notifyListeners();
    return {};
  }

  int referenceCount(CatalogKind kind, int id) => switch (kind) {
    CatalogKind.publishers =>
      games.getAll().where((game) => game.publisherId == id).length,
    CatalogKind.developers =>
      games.getAll().where((game) => game.developerIds.contains(id)).length +
          publishers
              .getAll()
              .where((publisher) => publisher.developerIds.contains(id))
              .length,
    CatalogKind.genres =>
      games.getAll().where((game) => game.genreIds.contains(id)).length,
    _ => 0,
  };
  Future<String?> delete(
    CatalogKind kind,
    int id, {
    bool permanent = false,
  }) async {
    final count = referenceCount(kind, id);
    if (count > 0) {
      return kind == CatalogKind.publishers
          ? 'Невозможно удалить издателя. С ним связано $count игр'
          : 'Невозможно удалить запись. С ней связано $count записей';
    }
    final previous = byId(kind, id);
    if (previous == null) return null;
    if (permanent) {
      _remove(kind, id);
    } else {
      final json = recordJson(previous)
        ..['deletedAt'] = DateTime.now().toIso8601String();
      _put(kind, decodeRecord(kind, json));
    }
    try {
      await _save(kind);
    } catch (_) {
      _put(kind, previous);
      return 'Не удалось сохранить удаление';
    }
    notifyListeners();
    return null;
  }

  Future<String?> restore(CatalogKind kind, int id) async {
    final previous = byId(kind, id);
    if (previous == null) return null;
    final json = recordJson(previous)..['deletedAt'] = null;
    final restored = decodeRecord(kind, json);
    final errors = validateRelations(kind, restored);
    if (errors.isNotEmpty) return errors.values.first;
    _put(kind, restored);
    try {
      await _save(kind);
    } catch (_) {
      _put(kind, previous);
      return 'Не удалось сохранить восстановление';
    }
    notifyListeners();
    return null;
  }

  void dismissNotice() {
    notice = null;
    notifyListeners();
  }
}
