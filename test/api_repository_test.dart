import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_catalog/models/game.dart';
import 'package:game_catalog/models/developer.dart';
import 'package:game_catalog/network/api_client.dart';
import 'package:game_catalog/network/app_exception.dart';
import 'package:game_catalog/network/request_handle.dart';
import 'package:game_catalog/repositories/api_catalog_repository.dart';
import 'package:game_catalog/repositories/catalog_repository.dart';
import 'package:game_catalog/state/catalog_provider.dart';
import 'helpers/fake_adapter.dart';

({ApiClient client, FakeAdapter adapter}) setup(
  FakeResponder respond, {
  Future<void> Function(Duration)? wait,
}) {
  final adapter = FakeAdapter(respond);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  return (
    client: ApiClient(client: dio, baseUrl: 'http://api.test', wait: wait),
    adapter: adapter,
  );
}

Map<String, dynamic> gameJson([String id = '1']) => {
  'id': id,
  'title': 'Игра $id',
  'sku': 'SKU-$id',
  'genre': 'RPG',
  'platform': 'PC',
  'releaseYear': 2024,
  'developerId': 1,
  'developerIds': [1],
  'genreIds': [1],
  'publisherId': 1,
  'description': 'Тестовая игра',
  'price': 0,
  'rating': 8,
  'ageRating': 12,
  'copiesTotal': 10,
  'copiesAvailable': 9,
};

void main() {
  test('сетевая ошибка refresh не завершает действующую сессию', () async {
    final fake = setup((_, _) async => jsonResponse({}, 401));
    var exits = 0;
    fake.client.refreshAccessToken = () async =>
        throw const NetworkException('Нет связи');
    fake.client.onSessionExpired = () => exits++;
    await expectLater(
      fake.client.request('GET', '/api/collections/games/records'),
      throwsA(isA<NetworkException>()),
    );
    expect(exits, 0);
  });
  test('401 вызывает одно обновление и повтор с новым Authorization', () async {
    var calls = 0;
    var refreshes = 0;
    final fake = setup((options, _) async {
      calls++;
      if (options.headers['Authorization'] == 'Bearer fresh') {
        return jsonResponse({
          'items': [],
          'page': 1,
          'perPage': 10,
          'totalItems': 0,
        });
      }
      return jsonResponse({'message': 'Истёк токен'}, 401);
    });
    fake.client.accessToken = () => 'expired';
    fake.client.refreshAccessToken = () async {
      refreshes++;
      return 'fresh';
    };
    await ApiCatalogRepository(fake.client, CatalogKind.games).list({});
    expect(calls, 2);
    expect(refreshes, 1);
  });
  test('неудачное обновление завершает сессию без цикла', () async {
    var calls = 0;
    var refreshes = 0;
    var exits = 0;
    final fake = setup((options, _) async {
      calls++;
      return jsonResponse({'message': 'Истёк токен'}, 401);
    });
    fake.client.accessToken = () => 'expired';
    fake.client.refreshAccessToken = () async {
      refreshes++;
      return null;
    };
    fake.client.onSessionExpired = () => exits++;
    await expectLater(
      ApiCatalogRepository(fake.client, CatalogKind.games).list({}),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(calls, 1);
    expect(refreshes, 1);
    expect(exits, 1);
  });
  test('список и серверная пагинация десериализуются', () async {
    final fake = setup(
      (options, _) async => jsonResponse({
        'items': [gameJson()],
        'page': 3,
        'perPage': 5,
        'totalItems': 14,
        'totalPages': 3,
      }),
    );
    final page = await ApiCatalogRepository(
      fake.client,
      CatalogKind.games,
    ).list({'search': 'Игра', 'page': 2, 'pageSize': 5, 'sort': 'title'});
    expect((page.content.single as Game).title, 'Игра 1');
    expect(page.currentPage, 2);
    expect(page.totalElements, 14);
    expect(fake.adapter.requests.single.queryParameters['page'], 3);
  });
  test('пустой ответ остаётся пустым состоянием', () async {
    final fake = setup(
      (_, __) async => jsonResponse({
        'items': [],
        'page': 1,
        'perPage': 10,
        'totalItems': 0,
      }),
    );
    final page = await ApiCatalogRepository(
      fake.client,
      CatalogKind.games,
    ).list({});
    expect(page.content, isEmpty);
  });
  test('HTTP 422 даёт ошибки под конкретными полями', () async {
    final fake = setup(
      (_, __) async => jsonResponse({
        'message': 'Ошибка валидации',
        'errors': {
          'sku': ['Артикул уже существует'],
        },
      }, 422),
    );
    final repository = ApiCatalogRepository(fake.client, CatalogKind.games);
    await expectLater(
      repository.put(Game.fromJson(gameJson()), create: true),
      throwsA(
        isA<ValidationException>().having(
          (error) => error.errors['sku']?.first,
          'sku',
          'Артикул уже существует',
        ),
      ),
    );
    expect(fake.adapter.requests, hasLength(1));
  });
  test(
    'недоступность сервера и таймаут переводятся в NetworkException',
    () async {
      for (final type in [
        DioExceptionType.connectionError,
        DioExceptionType.receiveTimeout,
      ]) {
        final fake = setup(
          (options, _) async =>
              throw DioException(requestOptions: options, type: type),
          wait: (_) async {},
        );
        await expectLater(
          ApiCatalogRepository(fake.client, CatalogKind.games).list({}),
          throwsA(isA<NetworkException>()),
        );
        expect(fake.adapter.requests, hasLength(4));
      }
    },
  );
  test('HTTP 409 и 500 превращаются в собственные исключения', () async {
    final conflict = setup(
      (_, __) async =>
          jsonResponse({'message': 'Нет экземпляров', 'relatedCount': 2}, 409),
    );
    await expectLater(
      ApiCatalogRepository(conflict.client, CatalogKind.games).claim('1'),
      throwsA(
        isA<ConflictException>().having(
          (error) => error.relatedCount,
          'relatedCount',
          2,
        ),
      ),
    );
    final server = setup(
      (_, __) async => jsonResponse({'message': 'Сбой'}, 500),
    );
    await expectLater(
      ApiCatalogRepository(server.client, CatalogKind.games).list({}),
      throwsA(isA<ServerException>()),
    );
  });
  test('отмена старого запроса не показывает сетевую ошибку', () async {
    final started = Completer<void>();
    final fake = setup((options, cancelFuture) async {
      started.complete();
      await cancelFuture;
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.cancel,
      );
    });
    final handle = RequestHandle();
    final request = ApiCatalogRepository(
      fake.client,
      CatalogKind.games,
    ).list({'search': 'W'}, handle: handle);
    await started.future;
    handle.cancel();
    await expectLater(request, throwsA(isA<RequestCancelledException>()));
  });
  test('GET повторяется, POST не повторяется', () async {
    var reads = 0;
    final fake = setup((options, _) async {
      if (options.method == 'GET') {
        reads++;
        if (reads < 3) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return jsonResponse({
          'items': [],
          'page': 1,
          'perPage': 10,
          'totalItems': 0,
        });
      }
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }, wait: (_) async {});
    await ApiCatalogRepository(fake.client, CatalogKind.games).list({});
    expect(reads, 3);
    await expectLater(
      ApiCatalogRepository(
        fake.client,
        CatalogKind.games,
      ).put(Game.fromJson(gameJson()), create: true),
      throwsA(isA<NetworkException>()),
    );
    expect(
      fake.adapter.requests.where((request) => request.method == 'POST'),
      hasLength(1),
    );
  });
  test(
    'кэш справочников повторно используется и сбрасывается после изменения',
    () async {
      final fake = setup((options, _) async {
        if (options.method == 'GET') {
          return jsonResponse({
            'items': [],
            'page': 1,
            'perPage': 1000,
            'totalItems': 0,
          });
        }
        return jsonResponse({
          'id': 11,
          'name': 'Студия',
          'country': 'Россия',
          'foundedYear': 2020,
          'website': 'https://example.com',
          'description': 'Разработка игр',
        });
      });
      final provider = CatalogProvider(client: fake.client);
      await provider.loadReferences();
      await provider.loadReferences();
      expect(
        fake.adapter.requests.where((r) => r.method == 'GET'),
        hasLength(3),
      );
      await provider.put(
        CatalogKind.developers,
        Developer.fromJson({
          'id': 11,
          'name': 'Студия',
          'country': 'Россия',
          'foundedYear': 2020,
          'website': 'https://example.com',
          'description': 'Разработка игр',
        }),
      );
      expect(
        fake.adapter.requests.where((r) => r.method == 'GET'),
        hasLength(6),
      );
    },
  );
}
