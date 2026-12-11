import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_catalog/export/admin_report.dart';
import 'package:game_catalog/export/admin_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final date = DateTime(2026, 12, 10, 15, 30);

  test('статистика экспортирует русские подписи и нулевые значения', () {
    final report = AdminReport.statistics({
      'users': 3,
      'games': 0,
    }, createdAt: date);
    expect(report.rows, [
      ['Пользователи', '3'],
      ['Игры', '0'],
    ]);
    expect(report.filename, 'statistics-2026-12-10.pdf');
  });
  test('роли экспортируют только публичные поля и сохраняют снимок', () {
    final users = [
      {
        'id': 1,
        'name': 'Алёна Ёлкина',
        'email': 'alena@example.com',
        'role': 'worker',
        'password': 'secret',
        'accessToken': 'secret',
      },
    ];
    final report = AdminReport.roles(users, createdAt: date);
    users[0]['role'] = 'admin';
    expect(report.rows.single, [
      '1',
      'Алёна Ёлкина',
      'alena@example.com',
      'Работник',
    ]);
    expect(report.filename, 'users-and-roles-2026-12-10.pdf');
    expect(report.rows.toString(), isNot(contains('secret')));
  });
  test('пустой список, неизвестные поля и роли не теряются', () {
    expect(AdminReport.roles([], createdAt: date).rows, isEmpty);
    expect(AdminReport.statistics({'other': 5}).rows.single, ['other', '5']);
    expect(
      AdminReport.roles([
        {'role': 'auditor'},
      ]).rows.single.last,
      'auditor',
    );
  });

  final examples = <String, AdminReport>{
    'statistics': AdminReport.statistics({
      'users': 3,
      'games': 25,
      'developers': 10,
    }, createdAt: date),
    'roles': AdminReport.roles([
      {
        'id': 1,
        'name': 'Пользователь',
        'email': 'user@example.com',
        'role': 'user',
      },
      {
        'id': 2,
        'name': 'Алёна Ёлкина',
        'email': 'worker@example.com',
        'role': 'worker',
      },
      {
        'id': 3,
        'name': 'Администратор',
        'email': 'admin@example.com',
        'role': 'admin',
      },
    ], createdAt: date),
    'empty-roles': AdminReport.roles([], createdAt: date),
    'many-roles': AdminReport.roles([
      for (var index = 1; index <= 120; index++)
        {
          'id': index,
          'name':
              'Пользователь $index с длинным именем для проверки переноса строки',
          'email': 'long.user.name.$index@example.com',
          'role': 'worker',
        },
    ], createdAt: date),
  };
  for (final entry in examples.entries) {
    test('валидный PDF: ${entry.key}', () async {
      final bytes = await buildAdminPdf(entry.value);
      expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
      final structure = latin1.decode(bytes);
      expect(structure, contains('/FontFile2'));
      expect(structure, contains('/ToUnicode'));
      expect(structure, contains('%%EOF'));
      if (const bool.fromEnvironment('WRITE_PDF_SAMPLES')) {
        final directory = Directory('build/pdf-samples')
          ..createSync(recursive: true);
        File('${directory.path}/${entry.key}.pdf').writeAsBytesSync(bytes);
      }
    });
  }
}
