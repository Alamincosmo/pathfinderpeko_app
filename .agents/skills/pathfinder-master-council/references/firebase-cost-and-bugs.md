# PATHFINDER — Firebase Cost Reference & Common Bug Patterns
## Felix & Reza's Reference Sheet

---

## FIREBASE COST CALCULATOR (2026 Pricing)

### Firestore
| Operation | Cost | Free Tier |
|-----------|------|-----------|
| Read | $0.06 / 100K | 50K/day |
| Write | $0.18 / 100K | 20K/day |
| Delete | $0.02 / 100K | 20K/day |
| Storage | $0.108 / GB | 1 GB |

### Pathfinder Read Budget Per User Per Day
| Action | Reads | Notes |
|--------|-------|-------|
| Load city state | 1 | Cached in Hive after first load |
| Leaderboard check | 1 | Cache 15 min in Hive |
| Squad status | 1 | Cache 5 min |
| Profile data | 0 | Always from Hive |
| Daily lesson data | 1 | Pre-fetched, cached in Hive |
| **TOTAL** | **4-5 reads/user/day** | |

### Monthly Cost Projection
| Users | Daily Reads | Monthly Cost |
|-------|-------------|--------------|
| 1,000 | 5,000 | ~$0.09 (free tier) |
| 10,000 | 50,000 | ~$0.90 |
| 50,000 | 250,000 | ~$4.50 |
| 100,000 | 500,000 | ~$9.00 |

**Strategy:** Stay under $10/month until 100K users with aggressive Hive caching.

---

## HIVE CACHING STRATEGY

```dart
// GOOD: Cache leaderboard for 15 minutes
Future<List<LeaderboardEntry>> getLeaderboard() async {
  final box = Hive.box('cache');
  final cached = box.get('leaderboard');
  final lastFetch = box.get('leaderboard_time') ?? 0;
  
  if (cached != null && 
      DateTime.now().millisecondsSinceEpoch - lastFetch < 900000) {
    return (cached as List).cast<LeaderboardEntry>();
  }
  
  // Only hit Firestore if cache is stale
  final fresh = await _fetchFromFirestore();
  box.put('leaderboard', fresh);
  box.put('leaderboard_time', DateTime.now().millisecondsSinceEpoch);
  return fresh;
}
```

---

## COMMON FLUTTER+FIREBASE BUGS IN PATHFINDER

### 🔴 CRITICAL BUGS

#### Bug 1: StreamBuilder Memory Leak
```dart
// ❌ WRONG - Never use Stream in StatefulWidget without canceling
class _CityScreenState extends State<CityScreen> {
  Stream<CityData>? cityStream;
  // Stream never canceled → memory leak
}

// ✅ CORRECT
class _CityScreenState extends State<CityScreen> {
  StreamSubscription<CityData>? _subscription;
  
  @override
  void dispose() {
    _subscription?.cancel(); // Always cancel!
    super.dispose();
  }
}
```

#### Bug 2: setState After Dispose
```dart
// ❌ WRONG
Future<void> loadData() async {
  final data = await fetchFromFirebase();
  setState(() => _data = data); // Widget might be disposed!
}

// ✅ CORRECT
Future<void> loadData() async {
  final data = await fetchFromFirebase();
  if (mounted) setState(() => _data = data); // Check mounted first!
}
```

#### Bug 3: Hive Box Not Opened
```dart
// ❌ WRONG - Will crash if box not opened
final city = Hive.box('city').get('current');

// ✅ CORRECT
if (!Hive.isBoxOpen('city')) {
  await Hive.openBox('city');
}
final city = Hive.box('city').get('current');
```

#### Bug 4: BuildContext Across Async Gap
```dart
// ❌ WRONG - Context might be invalid after await
Future<void> handleLogin() async {
  await Firebase.signIn();
  Navigator.of(context).pushNamed('/home'); // context could be stale!
}

// ✅ CORRECT
Future<void> handleLogin() async {
  await Firebase.signIn();
  if (!mounted) return;
  Navigator.of(context).pushNamed('/home');
}
```

### 🟡 MEDIUM BUGS

#### Bug 5: Flame + Flutter Widget Overlap
```dart
// Issue: Flame's GameWidget and Flutter widgets fight for touch events
// Fix: Use GameWidget with overlays, not Stack
GameWidget(
  game: pathfinderGame,
  overlayBuilderMap: {
    'HUD': (context, game) => HUDWidget(game: game as PathfinderGame),
  },
)
// Never put Flutter widgets in Stack over GameWidget
```

#### Bug 6: Large Hive Box Freeze
```dart
// ❌ WRONG - Loading entire box into memory
final allHistory = Hive.box<LessonHistory>('history').values.toList();

// ✅ CORRECT - Use LazyBox for large collections
final box = await Hive.openLazyBox<LessonHistory>('history');
final recent = await box.get(userId); // Loads only what you need
```

#### Bug 7: Leaderboard N+1 Query Problem
```dart
// ❌ WRONG - Fetches each user profile separately (N reads!)
for (final entry in leaderboard) {
  final user = await firestore.collection('users').doc(entry.userId).get();
}

// ✅ CORRECT - Denormalize into leaderboard document
// Store: { userId, displayName, avatar, score } directly in leaderboard
// No separate user reads needed
```

### 🟢 LOW RISK BUT IMPORTANT

#### Bug 8: Image Not Cached
```dart
// ❌ WRONG - Redownloads every time
Image.network(avatarUrl)

// ✅ CORRECT
CachedNetworkImage(
  imageUrl: avatarUrl,
  placeholder: (context, url) => const SkeletonAvatar(),
  errorWidget: (context, url, error) => const DefaultAvatar(),
)
```

---

## FLUTTER PERFORMANCE RULES

```dart
// 1. Use const everywhere possible
const Text('পাথফাইন্ডার') // Prevents rebuild

// 2. RepaintBoundary for expensive widgets
RepaintBoundary(
  child: AnimatedCityWidget(), // Isolated from parent repaints
)

// 3. ListView.builder, never ListView with children
ListView.builder(
  itemCount: leaderboard.length,
  itemBuilder: (context, i) => LeaderboardTile(entry: leaderboard[i]),
)

// 4. Image compression before upload
final compressed = await FlutterImageCompress.compressWithFile(
  file.path,
  quality: 75,
  minWidth: 512,
  minHeight: 512,
);

// 5. Deferred imports for heavy screens
import 'package:pathfinder/screens/city_screen.dart' deferred as cityScreen;
// Load only when user navigates there
```

---

## APP BUNDLE SIZE OPTIMIZATION

Target: <50MB installed

| Technique | Savings |
|-----------|---------|
| Split APK by ABI | ~30% |
| Compress PNG assets | ~20-40% |
| Remove unused packages | Variable |
| Deferred imports | ~10% |
| Use SVG for icons | Eliminates multi-res PNGs |
| `flutter build appbundle` instead of APK | ~20% smaller |

```bash
# Build commands for minimum size
flutter build appbundle --split-per-abi --obfuscate --split-debug-info=.debug/
```
