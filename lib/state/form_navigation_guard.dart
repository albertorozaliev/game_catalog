import 'package:flutter/foundation.dart';

class FormNavigationGuard extends ChangeNotifier {
  Future<bool> Function()? confirmLeave;
  Future<bool> mayNavigate() async => await confirmLeave?.call() ?? true;
}
