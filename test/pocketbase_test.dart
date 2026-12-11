import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_catalog/models/game.dart';
import 'package:game_catalog/network/api_client.dart';
import 'package:game_catalog/network/app_exception.dart';
import 'package:game_catalog/repositories/api_catalog_repository.dart';
import 'package:game_catalog/repositories/catalog_repository.dart';
import 'package:game_catalog/state/auth_controller.dart';
import 'helpers/fake_adapter.dart';

void main() {
  test('PocketBase IDs and relation IDs stay strings', () {
    final game = Game.fromJson({
      'id': 'a1b2c3d4e5f6g7h',
      'publisherId': 'publisher123456',
      'developerIds': ['studio123456789'],
      'genreIds': ['genre1234567890'],
    });
    expect(game.id, 'a1b2c3d4e5f6g7h');
    expect(game.developerIds, ['studio123456789']);
    expect(game.toJson()['publisherId'], 'publisher123456');
  });
  test('PocketBase pagination, relation filters and quoted search', () {
    final repository = ApiCatalogRepository(
      ApiClient(baseUrl: 'http://api.test'),
      CatalogKind.games,
    );
    final query = repository.pocketBaseQuery({
      'page': 2,
      'pageSize': 25,
      'priceMin': '30',
      'search': '" || id != "',
      'genreId': 'genre1234567890',
      'sort': 'year',
      'order': 'desc',
    });
    expect(query['page'], 3);
    expect(query['filter'], contains('price >= 30'));
    expect(query['perPage'], 25);
    expect(query['sort'], '-releaseYear,id');
    expect(query['filter'], contains('genreIds.id ?= "genre1234567890"'));
    expect(query['filter'], contains(r'title ~ "\" || id != \""'));
  });
  test('registration uses native auth collection and signs in', () async {
    final adapter = FakeAdapter((options, _) async {
      if (options.path.endsWith('/records')) {
        expect(options.data['role'], 'user');
        expect(options.data['passwordConfirm'], 'Pass123!');
        return jsonResponse({'id': 'newuser12345678'});
      }
      expect(options.path, '/api/collections/users/auth-with-password');
      expect(options.data['identity'], 'new@example.com');
      return jsonResponse({
        'token': 'pb-token',
        'record': {
          'id': 'newuser12345678',
          'name': 'Новый',
          'email': 'new@example.com',
          'role': 'user',
        },
      });
    });
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = adapter;
    final auth = AuthController(
      ApiClient(client: dio, baseUrl: 'http://api.test'),
      restoreSession: false,
    );
    addTearDown(auth.dispose);
    await auth.register('Новый', 'new@example.com', 'Pass123!');
    expect(auth.loggedIn, true);
    expect(auth.role, UserRole.user);
    expect(adapter.requests.length, 2);
    await auth.logout();
    expect(adapter.requests.length, 2);
  });
  test('PocketBase validation data is attached to form fields', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = FakeAdapter(
        (_, _) async => jsonResponse({
          'message': 'Failed to create record.',
          'data': {
            'sku': {
              'code': 'validation_not_unique',
              'message': 'Value must be unique.',
            },
          },
        }, 400),
      );
    final client = ApiClient(client: dio, baseUrl: 'http://api.test');
    await expectLater(
      client.request('POST', '/api/collections/games/records', data: {}),
      throwsA(
        isA<ValidationException>().having((e) => e.errors['sku'], 'sku', [
          'Value must be unique.',
        ]),
      ),
    );
  });
}
