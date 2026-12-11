import 'dart:convert';
import '../models/page.dart';
import '../models/json_helpers.dart';
import '../network/api_client.dart';
import '../network/request_handle.dart';
import 'catalog_repository.dart';

// Uses PocketBase's generated REST API directly; no custom server endpoints.
class ApiCatalogRepository {
  final ApiClient client;
  final CatalogKind kind;
  ApiCatalogRepository(this.client, this.kind);
  String get path => '/api/collections/${kind.path}/records';
  static String literal(Object? value) => jsonEncode(value?.toString() ?? '');

  Map<String, dynamic> pocketBaseQuery(Map<String, dynamic> query) {
    final deleted = query['deleted']?.toString();
    final filters = <String>[
      if (deleted != 'all') 'deletedAt ${deleted == 'true' ? '!=' : '='} ""',
    ];
    final search = query['search']?.toString().trim() ?? '';
    if (search.isNotEmpty) {
      final fields = switch (kind) {
        CatalogKind.games => ['title', 'sku'],
        CatalogKind.players => ['fullName', 'username', 'email'],
        CatalogKind.genres => ['name', 'description'],
        _ => ['name', 'country'],
      };
      filters.add(
        '(${fields.map((f) => '$f ~ ${literal(search)}').join(' || ')})',
      );
    }
    void add(String param, String field, String op) {
      final value = query[param];
      if (value != null && '$value'.isNotEmpty) {
        const numeric = {'releaseYear', 'foundedYear', 'price', 'ageRating'};
        if (numeric.contains(field)) {
          final number = num.tryParse('$value'.replaceAll(',', '.'));
          if (number != null && number.isFinite) {
            filters.add('$field $op $number');
          }
        } else {
          filters.add('$field $op ${literal(value)}');
        }
      }
    }

    if (kind == CatalogKind.games) {
      add('genreId', 'genreIds.id', '?=');
      add('developerId', 'developerIds.id', '?=');
      add('publisherId', 'publisherId', '=');
      add('platform', 'platform', '=');
      add('ageRating', 'ageRating', '=');
      add('yearMin', 'releaseYear', '>=');
      add('yearMax', 'releaseYear', '<=');
      add('priceMin', 'price', '>=');
      add('priceMax', 'price', '<=');
    } else if (kind == CatalogKind.developers ||
        kind == CatalogKind.publishers) {
      add('country', 'country', '=');
      add('yearMin', 'foundedYear', '>=');
      add('yearMax', 'foundedYear', '<=');
    } else if (kind == CatalogKind.players) {
      add('country', 'profile.country', '=');
      add('platform', 'profile.favoritePlatform', '=');
    } else if (query['hasGames'] == 'yes' || query['hasGames'] == 'no') {
      filters.add(
        'games_via_genreIds.id ${query['hasGames'] == 'yes' ? '!=' : '='} ""',
      );
    }
    final defaultSort = kind == CatalogKind.games
        ? 'title'
        : kind == CatalogKind.players
        ? 'fullName'
        : 'name';
    var sort = query['sort']?.toString() ?? defaultSort;
    if (sort == 'year') {
      sort = kind == CatalogKind.games ? 'releaseYear' : 'foundedYear';
    }
    if (sort == 'country' && kind == CatalogKind.players) {
      sort = 'profile.country';
    }
    const allowed = {
      'title',
      'name',
      'fullName',
      'username',
      'country',
      'profile.country',
      'releaseYear',
      'foundedYear',
      'price',
      'rating',
      'copiesAvailable',
    };
    if (!allowed.contains(sort)) sort = defaultSort;
    return {
      'page': jsonInt(query['page']) + 1,
      'perPage': jsonInt(query['pageSize'], 10),
      'sort': '${query['order'] == 'desc' ? '-' : ''}$sort,id',
      'filter': filters.join(' && '),
      if (kind == CatalogKind.games) 'expand': 'genreIds',
    };
  }

  Object decode(dynamic value) {
    final data = jsonObject(value);
    if (kind == CatalogKind.games) {
      final expanded = jsonObject(data['expand'])['genreIds'];
      data['genre'] = expanded is List && expanded.isNotEmpty
          ? expanded.first['name']
          : '';
    }
    return decodeRecord(kind, data);
  }

  Future<AppPage<Object>> list(
    Map<String, dynamic> query, {
    RequestHandle? handle,
  }) async {
    final response = await client.request(
      'GET',
      path,
      query: pocketBaseQuery(query),
      handle: handle,
    );
    final data = jsonObject(response.data);
    return AppPage<Object>(
      content: (data['items'] as List? ?? []).map(decode).toList(),
      currentPage: jsonInt(data['page'], 1) - 1,
      pageSize: jsonInt(data['perPage'], 10),
      totalElements: jsonInt(data['totalItems']),
    );
  }

  Future<Object> get(String id, {RequestHandle? handle}) async {
    final response = await client.request(
      'GET',
      '$path/$id',
      query: kind == CatalogKind.games ? {'expand': 'genreIds'} : null,
      handle: handle,
    );
    return decode(response.data);
  }

  Future<Object> put(Object record, {bool create = false}) async {
    final data = recordJson(record)..remove('id');
    data.remove('genre');
    data.remove('developerId');
    data['deletedAt'] ??= '';
    final response = await client.request(
      create ? 'POST' : 'PATCH',
      create ? path : '$path/${recordId(record)}',
      data: data,
    );
    return decode(response.data);
  }

  Future<void> delete(String id, {bool permanent = false}) async {
    await client.request(
      permanent ? 'DELETE' : 'PATCH',
      '$path/$id',
      data: permanent
          ? null
          : {'deletedAt': DateTime.now().toUtc().toIso8601String()},
    );
  }

  Future<Object> restore(String id) async {
    final response = await client.request(
      'PATCH',
      '$path/$id',
      data: {'deletedAt': ''},
    );
    return decode(response.data);
  }

  Future<void> bulkDelete(List<String> ids, {bool permanent = false}) async {
    await client.request(
      'POST',
      '/api/batch',
      data: {
        'requests': [
          for (final id in ids)
            {
              'method': permanent ? 'DELETE' : 'PATCH',
              'url': '$path/$id',
              if (!permanent)
                'body': {'deletedAt': DateTime.now().toUtc().toIso8601String()},
            },
        ],
      },
    );
  }

  Future<Object> claim(String id) async {
    await client.request(
      'POST',
      '/api/collections/game_claims/records',
      data: {'game': id, 'claimedBy': client.currentUserId?.call()},
    );
    return get(id);
  }
}
