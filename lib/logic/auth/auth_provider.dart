import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../data/models/user_model.dart';
import '../../services/auth_service.dart';
import '../../data/services/hive_service.dart';
import '../../services/firestore_service.dart';
import '../../services/squad_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final HiveService hiveService;

  UserModel? _currentUser;
  bool _isLoading = false;

  // Stream for Character Evolution animations
  final StreamController<int> _evolutionStreamController = StreamController<int>.broadcast();
  Stream<int> get onEvolution => _evolutionStreamController.stream;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  AuthProvider({required this.hiveService}) {
    _loadUserFromCache();
    _setupAuthSync();
  }

  void _loadUserFromCache() {
    _currentUser = hiveService.getCurrentUser();
    if (_currentUser != null) {
      _setupUserListener(_currentUser!.uid);
    }
    notifyListeners();
  }

  void _setupAuthSync() {
    _authService.authStateChanges.listen((firebaseUser) async {
      if (firebaseUser != null) {
        final cached = hiveService.getCurrentUser();
        if (cached == null || cached.uid != firebaseUser.uid) {
          final firestoreUser = await _firestoreService.getUser(firebaseUser.uid);
          if (firestoreUser != null) {
            _currentUser = firestoreUser;
            await hiveService.saveUser(firestoreUser);
            _setupUserListener(firebaseUser.uid);
            notifyListeners();
          }
        }
      } else {
        if (_currentUser != null) {
          await signOut();
        }
      }
    });
  }

  Future<void> _setupUserListener(String uid) async {
    // We no longer listen to onSnapshot to save costs. 
    // We just do a one-time get() and rely on optimistic UI updates.
    await refreshUser();
  }

  Future<void> refreshUser() async {
    final uid = _currentUser?.uid;
    if (uid == null) return;
    
    final updatedUser = await _firestoreService.getUser(uid);
    if (updatedUser != null) {
      // Automatically generate invite code if missing in Firestore
      if (updatedUser.inviteCode.isEmpty) {
        final squadService = SquadService();
        final code = await squadService.generateUniqueInviteCode();
        updatedUser.inviteCode = code;
        await _firestoreService.saveUser(updatedUser);
      }

      if (_currentUser != null) {
        if (_currentUser!.totalXP != updatedUser.totalXP) {
          _checkEvolutionAndBadges(updatedUser);
        }
      }
      _currentUser = updatedUser;
      await hiveService.saveUser(updatedUser);
      notifyListeners();
    }
  }

  // Optimistic UI Methods
  void deductHeartLocal() {
    if (_currentUser != null && _currentUser!.hearts > 0) {
      _currentUser!.hearts -= 1;
      hiveService.saveUser(_currentUser!);
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    hiveService.clearUser();
    notifyListeners();
  }

  void addCompletedLevel(String levelId) {
    if (_currentUser != null) {
      if (!_currentUser!.completedLevels.contains(levelId)) {
        _currentUser!.completedLevels.add(levelId);
        hiveService.saveUser(_currentUser!);
        notifyListeners();
      }
    }
  }

  void _checkEvolutionAndBadges(UserModel user) async {
    bool needsUpdate = false;
    int newStage = user.characterStage;

    if (user.totalXP >= 3000 && user.characterStage < 3) {
      newStage = 3;
    } else if (user.totalXP >= 800 && user.characterStage < 2) {
      newStage = 2;
    }

    if (newStage > user.characterStage) {
      user.characterStage = newStage;
      needsUpdate = true;
      _evolutionStreamController.add(newStage);
    }

    // Badge Check: if user has completed at least 8 levels total
    if (user.completedLevels.length >= 8 && !user.subjectBadges.contains("general")) {
      user.subjectBadges.add("general");
      needsUpdate = true;
      if (kDebugMode) print('🏆 Badge earned for general!');
    }

    if (needsUpdate) {
      await _firestoreService.saveUser(user);
    }
  }

  // Passing the partial new user from Onboarding
  Future<bool> signInWithGoogle({UserModel? newUserDetails}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final userCreds = await _authService.signInWithGoogle();
      if (userCreds != null && userCreds.user != null) {
        final uid = userCreds.user!.uid;
        
        // 1. Check if user exists in Firestore
        UserModel? existingUser = await _firestoreService.getUser(uid);

        if (existingUser != null) {
          // Returning user: Load data from Firestore
          _currentUser = existingUser;
          // Ensure they have buildings for their subjects if missing
          if (_currentUser!.cityBuildings.isEmpty && _currentUser!.subjects.isNotEmpty) {
             _currentUser!.cityBuildings = _generateBuildingsFromSubjects(_currentUser!.subjects);
          }
        } else {
          // New user: Combine Auth details with Onboarding form details
          _currentUser = (newUserDetails ?? UserModel(uid: uid, name: 'Player')).copyWith(
            email: userCreds.user!.email ?? '',
          );
          _currentUser!.uid = uid;
          
          // Generate buildings from selected subjects
          if (_currentUser!.cityBuildings.isEmpty && _currentUser!.subjects.isNotEmpty) {
            _currentUser!.cityBuildings = _generateBuildingsFromSubjects(_currentUser!.subjects);
          }
          
          // Save to Firestore
          await _firestoreService.saveUser(_currentUser!);
        }

        // 2. Save to Hive (Local Cache)
        await hiveService.saveUser(_currentUser!);
        
        // 3. Start listening to real-time changes
        _setupUserListener(uid);

        return true;
      }
    } catch (e) {
      if (kDebugMode) print("Auth Provider Error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return false;
  }
  List<BuildingModel> _generateBuildingsFromSubjects(List<String> subjects) {
    final List<BuildingModel> buildings = [];
    double startX = 0.50;
    double startY = 0.45;
    
    for (final subject in subjects) {
      buildings.add(BuildingModel(
        id: subject,
        name: subject,
        xPercent: startX,
        yPercent: startY,
        progressFilled: 0,
        progressTotal: 10,
      ));
      startX += 0.05;
      startY += 0.05;
    }
    return buildings;
  }

  Future<bool> signInWithEmailAndPassword(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final userCreds = await _authService.signInWithEmailAndPassword(email, password);
      if (userCreds != null && userCreds.user != null) {
        final uid = userCreds.user!.uid;
        
        UserModel? existingUser = await _firestoreService.getUser(uid);
        if (existingUser != null) {
          _currentUser = existingUser;
        } else {
          _currentUser = UserModel(
            uid: uid,
            name: email.split('@')[0],
            email: email,
          );
          await _firestoreService.saveUser(_currentUser!);
        }

        await hiveService.saveUser(_currentUser!);
        _setupUserListener(uid);
        return true;
      }
    } catch (e) {
      if (kDebugMode) print("Email Sign In Error: $e");
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return false;
  }

  Future<bool> registerWithEmailAndPassword({
    required String email,
    required String password,
    required UserModel newUserDetails,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final userCreds = await _authService.createUserWithEmailAndPassword(email, password);
      if (userCreds != null && userCreds.user != null) {
        final uid = userCreds.user!.uid;

        _currentUser = newUserDetails.copyWith(
          email: email,
        );
        _currentUser!.uid = uid;

        if (_currentUser!.cityBuildings.isEmpty && _currentUser!.subjects.isNotEmpty) {
          _currentUser!.cityBuildings = _generateBuildingsFromSubjects(_currentUser!.subjects);
        }

        await _firestoreService.saveUser(_currentUser!);
        await hiveService.saveUser(_currentUser!);
        _setupUserListener(uid);
        return true;
      }
    } catch (e) {
      if (kDebugMode) print("Email Registration Error: $e");
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return false;
  }

  // Demo Sign In
  Future<void> demoSignIn(String name, int age, List<String> subjects) async {
    _isLoading = true;
    notifyListeners();

    try {
      final uid = 'demo_${DateTime.now().millisecondsSinceEpoch}';
      
      final buildings = _generateBuildingsFromSubjects(subjects);

      _currentUser = UserModel(
        uid: uid,
        name: name,
        email: 'demo@pathfinder.com',
        dob: '2010-01-01', // Dummy DOB since we don't have age field
        cityBuildings: buildings,
        inviteCode: 'DM${uid.substring(uid.length - 4).toUpperCase()}',
      );

      // Save to local cache
      await hiveService.saveUser(_currentUser!);
    } catch (e) {
      if (kDebugMode) print("Demo Sign In Error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _userSubscription?.cancel();
    _userSubscription = null;
    try { await _authService.signOut(); } catch (_) {}
    await hiveService.clearUser();
    _currentUser = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _evolutionStreamController.close();
    super.dispose();
  }

  // Save the new layout of city buildings to Firestore and local cache
  Future<void> updateCityBuildings(List<BuildingModel> buildings) async {
    if (_currentUser == null) return;
    
    _currentUser!.cityBuildings = buildings;
    
    // Save to Firestore
    try {
      await _firestoreService.saveUser(_currentUser!);
    } catch (e) {
      print("Failed to save layout to Firestore: $e");
    }
    
    // Save locally
    await hiveService.saveUser(_currentUser!);
    notifyListeners();
  }
}
