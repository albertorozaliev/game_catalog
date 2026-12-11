import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:game_catalog/export/admin_report.dart';
import 'package:game_catalog/network/api_client.dart';
import 'package:game_catalog/screens/role_screens.dart';
import 'helpers/fake_adapter.dart';

Future<void> mount(
  WidgetTester tester, {
  bool stats = true,
  required FakeResponder responder,
  required Future<void> Function(AdminReport) exporter,
}) async {
  tester.view.physicalSize = const Size(360, 800);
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
  await tester.pumpWidget(
    Provider<ApiClient>.value(
      value: client,
      child: MaterialApp(
        home: AdminScreen(stats: stats, exportReport: exporter),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('экспорт статистики передаёт текущие данные и блокирует повтор', (
    tester,
  ) async {
    final done = Completer<void>();
    final reports = <AdminReport>[];
    await mount(
      tester,
      responder: (_, _) async => jsonResponse({'users': 3, 'games': 25}),
      exporter: (report) {
        reports.add(report);
        return done.future;
      },
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Экспорт в PDF'));
    await tester.pump();
    expect(find.text('Создаём PDF…'), findsOneWidget);
    expect(reports.single.rows, [
      ['Пользователи', '3'],
      ['Игры', '25'],
    ]);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('export-pdf')))
          .onPressed,
      isNull,
    );
    done.complete();
    await tester.pumpAndSettle();
    expect(find.text('Экспорт в PDF'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('экспорт ролей содержит русскую роль пользователя', (
    tester,
  ) async {
    AdminReport? exported;
    await mount(
      tester,
      stats: false,
      responder: (_, _) async => jsonResponse({
        'items': [
          {'id': 1, 'name': 'Алёна', 'email': 'a@example.com', 'role': 'admin'},
        ],
      }),
      exporter: (report) async {
        exported = report;
      },
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Экспорт в PDF'));
    await tester.pumpAndSettle();
    expect(exported!.rows.single.last, 'Администратор');
    expect(tester.takeException(), isNull);
  });
  testWidgets('экспорт недоступен во время загрузки и после ошибки API', (
    tester,
  ) async {
    final response = Completer<ResponseBody>();
    await mount(
      tester,
      responder: (_, _) => response.future,
      exporter: (_) async {},
    );
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('export-pdf')))
          .onPressed,
      isNull,
    );
    response.complete(jsonResponse({'message': 'Недоступно'}, 500));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('export-pdf')))
          .onPressed,
      isNull,
    );
  });
  testWidgets('сбой создания PDF позволяет повторить экспорт', (tester) async {
    var attempts = 0;
    await mount(
      tester,
      responder: (_, _) async => jsonResponse({'users': 0}),
      exporter: (_) async {
        if (++attempts == 1) throw StateError('test');
      },
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Экспорт в PDF'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Не удалось создать PDF'), findsOneWidget);
    await tester.tap(find.text('Экспорт в PDF'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
  });
}
