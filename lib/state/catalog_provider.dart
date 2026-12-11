import 'package:flutter/foundation.dart';
import '../models/page.dart';
import '../network/api_client.dart';
import '../network/app_exception.dart';
import '../network/request_handle.dart';
import '../repositories/api_catalog_repository.dart';
import '../repositories/catalog_repository.dart';

class SaveOutcome {
  final Object? record;
  final Map<String, String> errors;
  const SaveOutcome({this.record, this.errors = const {}});
}

class CatalogProvider extends ChangeNotifier {
  final ApiClient client;
  late final Map<CatalogKind, ApiCatalogRepository> repositories;
  final Map<CatalogKind, List<Object>> _referenceCache = {};
  final Map<CatalogKind, Map<String, Object>> _details = {};
  final Set<String> _busy = {};
  Future<void>? _loadingReferences;
  bool ready = true;
  String? notice;
  int debugDelayMs = 0;
  bool debugFail500 = false;

  CatalogProvider({ApiClient? client}) : client = client ?? ApiClient() {
    repositories = {
      for (final kind in CatalogKind.values)
        kind: ApiCatalogRepository(this.client, kind),
    };
  }
  bool isBusy(String key) => _busy.contains(key);
  List<Object> all(CatalogKind kind) =>
      List.unmodifiable(_referenceCache[kind] ?? []);
  List<Object> active(CatalogKind kind) =>
      all(kind).where((item) => recordDeletedAt(item) == null).toList();
  Object? byId(CatalogKind kind, String id) =>
      _details[kind]?[id] ??
      (all(kind).where((item) => recordId(item) == id).firstOrNull);
  void setDebug({int? delayMs, bool? fail500}) {
    if (delayMs != null) debugDelayMs = delayMs;
    if (fail500 != null) debugFail500 = fail500;
    notifyListeners();
  }

  Map<String, dynamic> withDebug(Map<String, dynamic> query) => {
    ...query,
    if (kDebugMode && debugDelayMs > 0) '__delay': debugDelayMs,
    if (kDebugMode && debugFail500) '__fail': 500,
  };

  Future<AppPage<Object>> fetchPage(
    CatalogKind kind,
    Map<String, dynamic> query, {
    RequestHandle? handle,
  }) async => repositories[kind]!.list(withDebug(query), handle: handle);

  Future<Object> fetchOne(
    CatalogKind kind,
    String id, {
    RequestHandle? handle,
  }) async {
    final record = await repositories[kind]!.get(id, handle: handle);
    (_details[kind] ??= {})[id] = record;
    notifyListeners();
    return record;
  }

  Future<void> loadReferences({bool force = false}) async {
    if (!force &&
        [
          CatalogKind.developers,
          CatalogKind.genres,
          CatalogKind.publishers,
        ].every(_referenceCache.containsKey)) {
      return;
    }
    if (!force && _loadingReferences != null) return _loadingReferences!;
    final future =
        Future.wait([
          for (final kind in [
            CatalogKind.developers,
            CatalogKind.genres,
            CatalogKind.publishers,
          ])
            repositories[kind]!.list({'page': 0, 'pageSize': 1000}),
        ]).then((pages) {
          for (var index = 0; index < pages.length; index++) {
            final kind = [
              CatalogKind.developers,
              CatalogKind.genres,
              CatalogKind.publishers,
            ][index];
            _referenceCache[kind] = pages[index].content;
          }
          notifyListeners();
        });
    _loadingReferences = future;
    try {
      await future;
    } finally {
      _loadingReferences = null;
    }
  }

  Future<T> _operation<T>(String key, Future<T> Function() action) async {
    if (_busy.contains(key)) {
      throw const AppException('Операция уже выполняется');
    }
    _busy.add(key);
    notifyListeners();
    try {
      return await action();
    } finally {
      _busy.remove(key);
      notifyListeners();
    }
  }

  Future<SaveOutcome> put(
    CatalogKind kind,
    Object record, {
    bool create = false,
  }) => _operation('save-${kind.name}-${recordId(record)}', () async {
    try {
      final saved = await repositories[kind]!.put(record, create: create);
      (_details[kind] ??= {})[recordId(saved)] = saved;
      if ([
        CatalogKind.developers,
        CatalogKind.genres,
        CatalogKind.publishers,
      ].contains(kind)) {
        _referenceCache.remove(kind);
        await loadReferences(force: true);
      }
      notifyListeners();
      return SaveOutcome(record: saved);
    } on ValidationException catch (error) {
      return SaveOutcome(
        errors: {
          for (final entry in error.errors.entries)
            entry.key: entry.value.isEmpty ? error.message : entry.value.first,
        },
      );
    }
  });

  Future<void> delete(CatalogKind kind, String id, {bool permanent = false}) =>
      _operation('delete-${kind.name}-$id', () async {
        await repositories[kind]!.delete(id, permanent: permanent);
        _details[kind]?.remove(id);
        if ([
          CatalogKind.developers,
          CatalogKind.genres,
          CatalogKind.publishers,
        ].contains(kind)) {
          _referenceCache.remove(kind);
          await loadReferences(force: true);
        }
        notifyListeners();
      });

  Future<void> bulkDelete(
    CatalogKind kind,
    List<String> ids, {
    bool permanent = false,
  }) => _operation('bulk-${kind.name}', () async {
    await repositories[kind]!.bulkDelete(ids, permanent: permanent);
    for (final id in ids) {
      _details[kind]?.remove(id);
    }
    if ([
      CatalogKind.developers,
      CatalogKind.genres,
      CatalogKind.publishers,
    ].contains(kind)) {
      _referenceCache.remove(kind);
      await loadReferences(force: true);
    }
    notifyListeners();
  });

  Future<Object> restore(CatalogKind kind, String id) =>
      _operation('restore-${kind.name}-$id', () async {
        final record = await repositories[kind]!.restore(id);
        (_details[kind] ??= {})[id] = record;
        if ([
          CatalogKind.developers,
          CatalogKind.genres,
          CatalogKind.publishers,
        ].contains(kind)) {
          _referenceCache.remove(kind);
          await loadReferences(force: true);
        }
        notifyListeners();
        return record;
      });

  Future<Object> claimGame(String id) =>
      _operation('claim-games-$id', () async {
        final record = await repositories[CatalogKind.games]!.claim(id);
        (_details[CatalogKind.games] ??= {})[id] = record;
        notifyListeners();
        return record;
      });
  void dismissNotice() {
    notice = null;
    notifyListeners();
  }
}
