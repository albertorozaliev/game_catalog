import 'package:flutter_test/flutter_test.dart';
import 'package:game_catalog/state/auth_controller.dart';

void main() {
  test('матрица прав ролей', () {
    expect(can(UserRole.user, Ability.readCatalog), isTrue);
    expect(can(UserRole.user, Ability.editCatalog), isFalse);
    expect(can(UserRole.user, Ability.readPlayers), isFalse);
    expect(can(UserRole.worker, Ability.editCatalog), isTrue);
    expect(can(UserRole.worker, Ability.claimGame), isTrue);
    expect(can(UserRole.worker, Ability.manageRoles), isFalse);
    expect(can(UserRole.worker, Ability.permanentDelete), isFalse);
    expect(can(UserRole.admin, Ability.manageRoles), isTrue);
    expect(can(UserRole.admin, Ability.restore), isTrue);
    expect(can(UserRole.admin, Ability.statistics), isTrue);
  });
}
