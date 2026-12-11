import 'dart:convert';

const roleLabels = {
  'user': 'Пользователь',
  'worker': 'Работник',
  'admin': 'Администратор',
};

const statisticLabels = {
  'users': 'Пользователи',
  'games': 'Игры',
  'developers': 'Разработчики',
  'genres': 'Жанры',
  'publishers': 'Издатели',
  'players': 'Игроки',
};

String reportValue(Object? value) => switch (value) {
  null => '—',
  Map() || List() => jsonEncode(value),
  _ => value.toString(),
};

/// A snapshot of the visible data, containing no session or credential fields.
class AdminReport {
  final String title;
  final String filePrefix;
  final List<String> columns;
  final List<List<String>> rows;
  final DateTime createdAt;

  AdminReport._({
    required this.title,
    required this.filePrefix,
    required this.columns,
    required List<List<String>> rows,
    required this.createdAt,
  }) : rows = List.unmodifiable(rows.map(List<String>.unmodifiable));

  factory AdminReport.statistics(Map data, {DateTime? createdAt}) =>
      AdminReport._(
        title: 'Статистика каталога',
        filePrefix: 'statistics',
        columns: const ['Показатель', 'Значение'],
        rows: [
          for (final entry in data.entries)
            [
              statisticLabels[entry.key] ?? '${entry.key}',
              reportValue(entry.value),
            ],
        ],
        createdAt: createdAt ?? DateTime.now(),
      );

  factory AdminReport.roles(List data, {DateTime? createdAt}) => AdminReport._(
    title: 'Пользователи и роли',
    filePrefix: 'users-and-roles',
    columns: const ['ID', 'Имя', 'Почта', 'Роль'],
    rows: [
      for (final user in data.cast<Map>())
        [
          reportValue(user['id']),
          reportValue(user['name']),
          reportValue(user['email']),
          roleLabels[user['role']] ?? reportValue(user['role']),
        ],
    ],
    createdAt: createdAt ?? DateTime.now(),
  );

  String get filename =>
      '$filePrefix-${createdAt.toIso8601String().substring(0, 10)}.pdf';
}
