import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:game_catalog/main.dart' show CatalogShell;
import 'package:game_catalog/data/demo_data.dart';
import 'package:game_catalog/network/api_client.dart';
import 'package:game_catalog/repositories/catalog_repository.dart';
import 'package:game_catalog/screens/catalog_list_screen.dart';
import 'package:game_catalog/screens/catalog_form_screen.dart';
import 'package:game_catalog/screens/catalog_detail_screen.dart';
import 'package:game_catalog/screens/auth_screen.dart';
import 'package:game_catalog/screens/role_screens.dart';
import 'package:game_catalog/state/auth_controller.dart';
import 'package:game_catalog/state/catalog_provider.dart';
import 'package:game_catalog/state/form_navigation_guard.dart';
import 'helpers/fake_adapter.dart';

final fixtures = <String, List<Object>>{
  'games': DemoData.games(),
  'developers': DemoData.developers(),
  'genres': DemoData.genres(),
  'publishers': DemoData.publishers(),
  'players': DemoData.players(),
};
Future<ResponseBody> respond(RequestOptions options, Future<void>? _) async {
  final path = options.uri.path;
  if (path == '/api/collections/users/records') {
    return jsonResponse({
      'items': [
        {
          'id': 1,
          'name': 'Администратор',
          'email': 'long-name@example.com',
          'role': 'admin',
        },
      ],
    });
  }
  if (path == '/api/collections/statistics/records/catalogstats001') {
    return jsonResponse({'games': 25, 'players': 10});
  }
  final parts = path.split('/');
  final records = fixtures[parts[3]] ?? [];
  if (parts.length > 5) return jsonResponse(recordJson(records.first));
  return jsonResponse({
    'items': records.take(10).map(recordJson).toList(),
    'page': 1,
    'perPage': 10,
    'totalItems': records.length,
  });
}

Future<GoRouter> mount(
  WidgetTester tester, {
  String route = '/genres',
  double width = 1280,
  UserRole role = UserRole.admin,
  FakeResponder responder = respond,
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = FakeAdapter(responder);
  final client = ApiClient(
    client: dio,
    baseUrl: 'http://api.test',
    wait: (_) async {},
  );
  final auth = AuthController(client, restoreSession: false)
    ..useTestSession(userRole: role);
  final catalog = CatalogProvider(client: client);
  final router = GoRouter(
    initialLocation: route,
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const AuthScreen()),
      GoRoute(
        path: '/register',
        builder: (_, _) => const AuthScreen(registration: true),
      ),
      GoRoute(path: '/denied', builder: (_, _) => const DeniedScreen()),
      ShellRoute(
        builder: (_, _, child) => CatalogShell(child: child),
        routes: [
          GoRoute(path: '/admin', builder: (_, _) => const AdminScreen()),
          GoRoute(
            path: '/stats',
            builder: (_, _) => const AdminScreen(stats: true),
          ),
          GoRoute(path: '/work', builder: (_, _) => const WorkerScreen()),
          for (final kind in CatalogKind.values) ...[
            GoRoute(
              path: '/${kind.path}',
              builder: (_, _) => CatalogListScreen(kind: kind),
            ),
            GoRoute(
              path: '/${kind.path}/new',
              builder: (_, _) => CatalogFormScreen(kind: kind),
            ),
            GoRoute(
              path: '/${kind.path}/1/edit',
              builder: (_, _) => CatalogFormScreen(kind: kind, id: '1'),
            ),
            GoRoute(
              path: '/${kind.path}/1',
              builder: (_, _) => CatalogDetailScreen(kind: kind, id: '1'),
            ),
          ],
        ],
      ),
    ],
  );
  addTearDown(() {
    router.dispose();
    auth.dispose();
    catalog.dispose();
  });
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: client),
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<CatalogProvider>.value(value: catalog),
        ChangeNotifierProvider(create: (_) => FormNavigationGuard()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return router;
}

void main() {
  testWidgets('индикатор виден до завершения запроса', (tester) async {
    final gate = Completer<ResponseBody>();
    await mount(
      tester,
      settle: false,
      responder: (options, cancel) =>
          options.uri.path == '/api/collections/genres/records'
          ? gate.future
          : respond(options, cancel),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    gate.complete(
      jsonResponse({'items': [], 'page': 1, 'perPage': 10, 'totalItems': 0}),
    );
    await tester.pumpAndSettle();
  });
  testWidgets('пустой результат объяснён пользователю', (tester) async {
    await mount(
      tester,
      responder: (_, _) async => jsonResponse({
        'items': [],
        'page': 1,
        'perPage': 10,
        'totalItems': 0,
      }),
    );
    expect(find.text('Жанры не найдены'), findsOneWidget);
  });
  testWidgets('ошибка сети и повтор восстанавливают список без перезагрузки', (
    tester,
  ) async {
    var offline = true;
    await mount(
      tester,
      responder: (options, cancel) async {
        if (offline) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return respond(options, cancel);
      },
    );
    expect(find.textContaining('Нет связи с сервером'), findsOneWidget);
    offline = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text('Повторить'), findsNothing);
  });
  testWidgets('форма не отправляет пустое обязательное название', (
    tester,
  ) async {
    var writes = 0;
    await mount(
      tester,
      route: '/genres/new',
      responder: (options, cancel) async {
        if (options.method == 'POST') writes++;
        return respond(options, cancel);
      },
    );
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Введите'), findsWidgets);
    expect(writes, 0);
  });
  testWidgets('обычный пользователь не видит изменения, игроков и роли', (
    tester,
  ) async {
    await mount(tester, role: UserRole.user);
    expect(find.text('Добавить'), findsNothing);
    expect(find.byTooltip('Изменить'), findsNothing);
    expect(find.text('Игроки'), findsNothing);
    expect(find.text('Роли'), findsNothing);
  });
  testWidgets('административный экран предлагает повтор при ошибке', (
    tester,
  ) async {
    var failing = true;
    await mount(
      tester,
      route: '/admin',
      responder: (options, cancel) async => failing
          ? jsonResponse({'message': 'Сервер недоступен'}, 500)
          : respond(options, cancel),
    );
    expect(find.text('Повторить'), findsOneWidget);
    failing = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButton<String>), findsOneWidget);
  });
  testWidgets('Tab проходит поля входа по порядку, Enter запускает валидацию', (
    tester,
  ) async {
    await mount(tester, route: '/login', width: 360);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).at(0))
          .focusNode
          .hasFocus,
      isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).at(1))
          .focusNode
          .hasFocus,
      isTrue,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Укажите пароль'), findsOneWidget);
  });
  for (final width in [360.0, 768.0, 1280.0, 1920.0]) {
    testWidgets('все экраны без переполнения при ширине $width', (
      tester,
    ) async {
      final router = await mount(tester, width: width);
      final routes = [
        '/login',
        '/register',
        '/denied',
        '/admin',
        '/stats',
        '/work',
        for (final kind in CatalogKind.values) ...[
          '/${kind.path}',
          '/${kind.path}/new',
          '/${kind.path}/1',
          '/${kind.path}/1/edit',
        ],
      ];
      for (final route in routes) {
        router.go(route);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$route at $width');
      }
    });
  }
  testWidgets('живое изменение ширины меняет навигацию и карточки на таблицу', (
    tester,
  ) async {
    await mount(tester, width: 360);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(DataTable), findsNothing);
    tester.view.physicalSize = const Size(768, 900);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    final tiles = find.descendant(
      of: find.byType(Card),
      matching: find.byType(ListTile),
    );
    expect(
      tester.getTopLeft(tiles.at(0)).dy,
      tester.getTopLeft(tiles.at(1)).dy,
    );
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isTrue,
    );
    tester.view.physicalSize = const Size(1920, 900);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
