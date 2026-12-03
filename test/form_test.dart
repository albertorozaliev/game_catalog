import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:game_catalog/main.dart';
import 'package:game_catalog/state/catalog_provider.dart';
import 'package:game_catalog/state/form_navigation_guard.dart';

void main() {
  Future<void> mountApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1600, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    appRouter.go('/games');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CatalogProvider()),
          ChangeNotifierProvider(create: (_) => FormNavigationGuard()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('ошибки полей и каскад разработчиков', (tester) async {
    await mountApp(tester);
    await tester.tap(find.text('Добавить'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Введите название игры'), findsOneWidget);
    expect(find.text('Выберите издателя'), findsOneWidget);
    expect(
      find.textContaining('Выберите хотя бы одного: разработчики'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>).first);
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CD Projekt').last);
    await tester.pumpAndSettle();
    expect(find.text('CD Projekt Red'), findsOneWidget);
    expect(find.text('Mojang Studios'), findsNothing);
  });

  testWidgets('редактирование существующей игры и профиля', (tester) async {
    await mountApp(tester);
    appRouter.go('/games/1/edit');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Артикул'), findsOneWidget);

    appRouter.go('/players/1/edit');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Любимая платформа'), findsOneWidget);
  });

  testWidgets('несохранённые изменения требуют подтверждения', (tester) async {
    await mountApp(tester);
    appRouter.go('/games/new');
    await tester.pumpAndSettle();
    final titleField = find.byType(TextFormField).first;
    await tester.enterText(titleField, 'Новая игра');
    await tester.ensureVisible(find.text('Отмена'));
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'У вас есть несохранённые изменения. Вы действительно хотите покинуть страницу?',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Остаться'));
    await tester.pumpAndSettle();
    expect(find.text('Сохранить'), findsOneWidget);
    await tester.ensureVisible(find.text('Отмена'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Выйти без сохранения'));
    await tester.pumpAndSettle();
    expect(find.text('Каталог игр'), findsOneWidget);
  });

  testWidgets('поиск и страницы списка игр работают вместе', (tester) async {
    await mountApp(tester);
    expect(find.text('Страница 1 из 3'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('games-search')), 'Elden');
    await tester.pumpAndSettle();
    expect(find.text('Elden Ring'), findsOneWidget);
    expect(find.text('The Witcher 3'), findsNothing);
    expect(find.text('Записей: 1'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('games-search')), '');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Следующая страница'));
    await tester.tap(find.byTooltip('Следующая страница'));
    await tester.pumpAndSettle();
    expect(find.text('Страница 2 из 3'), findsOneWidget);
  });
  testWidgets('дубликаты SKU и почты показываются под полями', (tester) async {
    await mountApp(tester);
    appRouter.go('/games/1/edit');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), ' GC-0002 ');
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Игра с таким артикулом уже существует'), findsOneWidget);
    appRouter.go('/players/1/edit');
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(2),
      ' PLAYER2@EXAMPLE.COM ',
    );
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(
      find.text('Игрок с такой электронной почтой уже существует'),
      findsOneWidget,
    );
  });
  testWidgets('смена издателя удаляет неподходящих разработчиков', (
    tester,
  ) async {
    await mountApp(tester);
    appRouter.go('/games/1/edit');
    await tester.pumpAndSettle();
    expect(find.text('CD Projekt Red'), findsOneWidget);
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>).first);
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xbox Game Studios').last);
    await tester.pumpAndSettle();
    expect(find.text('Mojang Studios'), findsOneWidget);
    expect(find.text('CD Projekt Red'), findsNothing);
    expect(
      find.textContaining('Выберите хотя бы одного: разработчики'),
      findsOneWidget,
    );
  });
  testWidgets('создание каждой сущности через общую форму', (tester) async {
    await mountApp(tester);
    Future<void> fillAndSave(String route, List<String> values) async {
      appRouter.go(route);
      await tester.pumpAndSettle();
      for (var i = 0; i < values.length; i++) {
        if (values[i].isEmpty) continue;
        final field = find.byType(TextFormField).at(i);
        await tester.ensureVisible(field);
        await tester.enterText(field, values[i]);
      }
      await tester.ensureVisible(find.text('Сохранить'));
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
    }

    await fillAndSave('/genres/new', ['Тактика', 'Тактические игры']);
    expect(find.text('Тактика'), findsWidgets);
    await fillAndSave('/developers/new', [
      'Тестовая студия',
      'Россия',
      '2020',
      'Разработка игр',
      'https://studio.example.com',
    ]);
    expect(find.text('Год основания'), findsOneWidget);

    appRouter.go('/publishers/new');
    await tester.pumpAndSettle();
    final publisherFields = [
      'Тестовый издатель',
      'Россия',
      '2021',
      'publish@test.ru',
      'https://publisher.example.com',
    ];
    for (var i = 0; i < publisherFields.length; i++) {
      await tester.enterText(
        find.byType(TextFormField).at(i),
        publisherFields[i],
      );
    }
    await tester.tap(find.text('Тестовая студия'));
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Студии-партнёры'), findsOneWidget);

    await fillAndSave('/players/new', [
      'Тестовый игрок',
      'testplayer',
      'testplayer@example.com',
      'Россия',
      'PC',
      '2025-01-01',
      'Любит игры',
    ]);
    expect(find.text('Любимая платформа'), findsOneWidget);

    appRouter.go('/games/new');
    await tester.pumpAndSettle();
    final gameFields = [
      'Игра для проверки',
      'TEST-001',
      'Тестовая компьютерная игра',
      'PC',
      '2025',
      '0',
      '8',
      '12',
      '',
      '10',
      '9',
    ];
    for (var i = 0; i < gameFields.length; i++) {
      if (gameFields[i].isEmpty) continue;
      final field = find.byType(TextFormField).at(i);
      await tester.ensureVisible(field);
      await tester.enterText(field, gameFields[i]);
    }
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>).first);
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Тестовый издатель').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Тестовая студия'));
    await tester.tap(find.text('Тестовая студия'));
    await tester.ensureVisible(find.text('Тактика'));
    await tester.tap(find.text('Тактика'));
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Артикул'), findsOneWidget);
    expect(find.text('TEST-001'), findsOneWidget);
  });
}
