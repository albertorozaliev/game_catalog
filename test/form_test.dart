import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:game_catalog/main.dart';
import 'package:game_catalog/network/api_client.dart';
import 'package:game_catalog/state/catalog_provider.dart';
import 'package:game_catalog/state/form_navigation_guard.dart';
import 'package:game_catalog/state/auth_controller.dart';
import 'helpers/fake_adapter.dart';

Future<void> mount(
  WidgetTester tester,
  FakeAdapter adapter, {
  String route = '/games',
}) async {
  tester.view.physicalSize = const Size(1600, 1500);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  authController.useTestSession();
  appRouter.go(route);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: authController),
        ChangeNotifierProvider(
          create: (_) => CatalogProvider(
            client: ApiClient(
              client: dio,
              baseUrl: 'http://api.test',
              wait: (_) async {},
            ),
          ),
        ),
        ChangeNotifierProvider(create: (_) => FormNavigationGuard()),
      ],
      child: const MyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('список показывает загрузку, пустой ответ, ошибку и повтор', (
    tester,
  ) async {
    final completer = Completer<ResponseBody>();
    var reads = 0;
    final adapter = FakeAdapter((options, _) async {
      if (options.uri.path == '/api/collections/games/records') {
        reads++;
        if (reads == 1) return completer.future;
        if (reads == 2) {
          return jsonResponse({'message': 'Тестовая ошибка'}, 500);
        }
      }
      return jsonResponse({
        'items': [],
        'page': 1,
        'perPage': 10,
        'totalItems': 0,
      });
    });
    tester.view.physicalSize = const Size(1600, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = adapter;
    authController.useTestSession();
    appRouter.go('/games');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: authController),
          ChangeNotifierProvider(
            create: (_) => CatalogProvider(
              client: ApiClient(
                client: dio,
                baseUrl: 'http://api.test',
                wait: (_) async {},
              ),
            ),
          ),
          ChangeNotifierProvider(create: (_) => FormNavigationGuard()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    completer.complete(
      jsonResponse({'items': [], 'page': 1, 'perPage': 10, 'totalItems': 0}),
    );
    await tester.pumpAndSettle();
    expect(find.text('Игры не найдены'), findsOneWidget);
    await tester.tap(find.byTooltip('Обновить'));
    await tester.pumpAndSettle();
    expect(find.text('Повторить'), findsOneWidget);
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Игры не найдены'), findsOneWidget);
  });
  testWidgets('серверная ошибка 422 появляется под полем формы', (
    tester,
  ) async {
    final adapter = FakeAdapter((options, _) async {
      if (options.method == 'POST') {
        return jsonResponse({
          'message': 'Ошибка валидации',
          'errors': {
            'email': ['Почта уже занята на сервере'],
          },
        }, 422);
      }
      return jsonResponse({
        'items': [],
        'page': 1,
        'perPage': 10,
        'totalItems': 0,
      });
    });
    await mount(tester, adapter, route: '/players/new');
    final values = [
      'Тестовый игрок',
      'testplayer',
      'test@example.com',
      'Россия',
      'PC',
      '2024-01-01',
      'Любит игры',
    ];
    for (var index = 0; index < values.length; index++) {
      final field = find.byType(TextFormField).at(index);
      await tester.ensureVisible(field);
      await tester.enterText(field, values[index]);
    }
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Почта уже занята на сервере'), findsOneWidget);
    expect(adapter.requests.where((r) => r.method == 'POST'), hasLength(1));
  });
}
