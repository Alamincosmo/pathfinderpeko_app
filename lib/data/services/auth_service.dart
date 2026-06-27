import '../models/user_model.dart';

class AuthService {
  Future<UserModel?> signInWithGoogle() async {
    // Simulated Google Sign In for Demo Mode
    await Future.delayed(const Duration(milliseconds: 800));
    return UserModel(
      uid: 'demo_user',
      name: 'Player 1',
      email: 'player@example.com',
    );
  }

  Future<void> signOut() async {
    // Simulated sign out
  }
}
