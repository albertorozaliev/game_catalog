import 'package:flutter_test/flutter_test.dart';
import 'package:game_catalog/data/demo_data.dart';
import 'package:game_catalog/models/game.dart';
import 'package:game_catalog/models/developer.dart';
import 'package:game_catalog/models/genre.dart';
import 'package:game_catalog/models/player.dart';
import 'package:game_catalog/models/publisher.dart';
import 'package:game_catalog/models/page.dart';
import 'package:game_catalog/state/auth_controller.dart';

void main() {
  test('Game: JSON сохраняет цену, связи и остатки', () {
    final source = DemoData.games().first;
    expect(Game.fromJson(source.toJson()).toJson(), source.toJson());
  });
  test('Developer: JSON сохраняет описание и сайт', () {
    final source = DemoData.developers().first;
    expect(Developer.fromJson(source.toJson()).toJson(), source.toJson());
  });
  test('Genre: JSON сохраняет описание', () {
    final source = DemoData.genres().first;
    expect(Genre.fromJson(source.toJson()).toJson(), source.toJson());
  });
  test('Publisher: JSON сохраняет студии-партнёры', () {
    final source = DemoData.publishers().first;
    expect(Publisher.fromJson(source.toJson()).toJson(), source.toJson());
  });
  test('Player: JSON сохраняет вложенный профиль и дату', () {
    final source = DemoData.players().first;
    expect(Player.fromJson(source.toJson()).toJson(), source.toJson());
  });
  test('user не получает ни одного права изменения', () {
    expect(Ability.values.where((ability) => can(UserRole.user, ability)), [
      Ability.readCatalog,
    ]);
  });
  test(
    'worker не может управлять ролями, восстанавливать и удалять навсегда',
    () {
      for (final ability in [
        Ability.manageRoles,
        Ability.restore,
        Ability.permanentDelete,
        Ability.statistics,
      ]) {
        expect(can(UserRole.worker, ability), isFalse);
      }
      expect(can(UserRole.worker, Ability.editCatalog), isTrue);
    },
  );
  test('admin имеет все явно перечисленные права', () {
    for (final ability in Ability.values) {
      expect(can(UserRole.admin, ability), isTrue);
    }
  });
  test('пустая страница не предлагает переход за границы', () {
    final page = AppPage<int>(
      content: [],
      currentPage: 0,
      pageSize: 10,
      totalElements: 0,
    );
    expect(page.totalPages, 1);
    expect(page.hasPrevious, isFalse);
    expect(page.hasNext, isFalse);
  });
  test('последняя неполная страница учитывается', () {
    final page = AppPage<int>(
      content: [21],
      currentPage: 2,
      pageSize: 10,
      totalElements: 21,
    );
    expect(page.totalPages, 3);
    expect(page.hasPrevious, isTrue);
    expect(page.hasNext, isFalse);
  });
}
