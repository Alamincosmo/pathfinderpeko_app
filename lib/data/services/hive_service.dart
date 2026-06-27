import 'package:hive_flutter/hive_flutter.dart';
import '../models/user_model.dart';

class HiveService {
  static const String userBoxName = 'userBox';
  static const String currentUserKey = 'currentUser';

  Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(UserModelAdapter());
    await Hive.openBox<UserModel>(userBoxName);
  }

  Box<UserModel> get _userBox => Hive.box<UserModel>(userBoxName);

  Future<void> saveUser(UserModel user) async {
    await _userBox.put(currentUserKey, user);
  }

  UserModel? getCurrentUser() {
    return _userBox.get(currentUserKey);
  }

  Future<void> clearUser() async {
    await _userBox.delete(currentUserKey);
  }
}
