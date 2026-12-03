import 'dart:convert';
import 'dart:io';
import 'package:game_catalog/data/demo_data.dart';

void main() {
  final data = {
    'games': DemoData.games().map((value) => value.toJson()).toList(),
    'developers': DemoData.developers().map((value) => value.toJson()).toList(),
    'genres': DemoData.genres().map((value) => value.toJson()).toList(),
    'publishers': DemoData.publishers().map((value) => value.toJson()).toList(),
    'players': DemoData.players().map((value) => value.toJson()).toList(),
  };
  File(
    'server/seed.json',
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
}
