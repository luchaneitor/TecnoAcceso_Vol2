import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import 'db_service.dart';

class AuthService extends ChangeNotifier {
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.tipo == 'admin';

  Future<bool> login(
      String username, String password, String dependencia) async {
    final row = await DBService.getUser(username, password, dependencia);
    if (row == null) {
      return false;
    }
    _currentUser = AppUser.fromMap(row);
    notifyListeners();
    return true;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }
}
