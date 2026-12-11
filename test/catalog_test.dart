import 'package:flutter_test/flutter_test.dart';
import 'package:game_catalog/data/demo_data.dart';
import 'package:game_catalog/models/developer.dart';
import 'package:game_catalog/models/game.dart';
import 'package:game_catalog/models/genre.dart';
import 'package:game_catalog/models/player.dart';
import 'package:game_catalog/models/publisher.dart';

void main() {
  test('модели читают старые и неполные JSON-записи', () {
    final game = Game.fromJson({
      'id': 1,
      'title': 'Игра',
      'developerId': 2,
      'developerIds': null,
      'deletedAt': 'не дата',
    });
    expect(game.developerIds, ['2']);
    expect(game.deletedAt, isNull);
    expect(Developer.fromJson({'name': null}).name, '');
    expect(Genre.fromJson({}).description, '');
    expect(
      Publisher.fromJson({
        'developerIds': [1, null, '2'],
      }).developerIds,
      ['1', '2'],
    );
    expect(Player.fromJson({'profile': null}).profile.country, '');
    expect(
      PlayerProfile.fromJson({'registrationDate': null}).registrationDate,
      DateTime(2000),
    );
  });
  test('серверные начальные данные взяты из каталога работы №3', () {
    expect(DemoData.games(), hasLength(25));
    expect(DemoData.developers(), hasLength(10));
    expect(DemoData.genres(), hasLength(8));
    expect(DemoData.publishers(), hasLength(6));
    expect(DemoData.players(), hasLength(10));
  });
}
