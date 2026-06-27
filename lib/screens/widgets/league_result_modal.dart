import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../logic/auth/auth_provider.dart';
import '../../services/ship_config_service.dart';
import '../../logic/squad_provider.dart';
import '../../services/squad_service.dart';

// ═══════════════════════════════════════════════════════════
// LeagueResultScreen — Duolingo 3D White/Green Theme
//
// Shown when: user opens app AND lastLeagueResult.seen == false
// Data: lastLeagueResult = { rank, tier, podium[], mySquad{}, seen }
// podium item = { squadName, shipLevel, weeklyXP, rank }
//
// Flow:
//  1. Show podium + my result
//  2. User taps "নতুন সপ্তাহ শুরু করো"
//  3. Firestore: lastLeagueResult.seen = true
//  4. checkAndMigrateLeague() → join new league
//  5. Navigate to league page
// ═══════════════════════════════════════════════════════════
class LeagueResultScreen extends StatefulWidget {
  final Map<String, dynamic> resultData;
  final VoidCallback onContinue;

  const LeagueResultScreen({
    super.key,
    required this.resultData,
    required this.onContinue,
  });

  @override
  State<LeagueResultScreen> createState() => _LeagueResultScreenState();
}

class _LeagueResultScreenState extends State<LeagueResultScreen> {
  bool _isLoading = false;

  Future<void> _onContinue() async {
    setState(() => _isLoading = true);
    try {
      final auth = context.read<AuthProvider>();
      final user = auth.currentUser;
      if (user != null) {
        // 1. Mark result as seen
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'lastLeagueResult.seen': true});
        await auth.refreshUser();

        // 2. Migrate to new league (join new week)
        if (user.squadId != null && user.squadId!.isNotEmpty &&
            user.currentLeagueId != null) {
          final service = SquadService();
          final newLeagueId = await service.checkAndMigrateLeague(
            user.squadId!,
            user.currentLeagueId!,
          );
          if (newLeagueId.isNotEmpty && mounted) {
            await context.read<SquadProvider>().initialize(
              uid: user.uid,
              squadId: user.squadId,
              leagueId: newLeagueId,
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) print('[LeagueResult] Continue error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    final List<dynamic> podium = widget.resultData['podium'] ?? [];
    final Map<String, dynamic>? mySquad = widget.resultData['mySquad'];
    final String tier = widget.resultData['tier'] ?? 'Bronze';
    final int myRank = widget.resultData['rank'] ?? 0;
    final shipService = context.read<ShipConfigService>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ── HEADER ───────────────────────────────────────
            _buildHeader(tier, myRank),

            // ── CONTENT ──────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    // Top 3 Podium
                    if (podium.isNotEmpty) ...[
                      _buildSectionTitle('শীর্ষ ৩ দল 🏆'),
                      const SizedBox(height: 12),
                      _buildPodiumVisual(podium, shipService),
                      const SizedBox(height: 20),
                      _buildSectionTitle('র‍্যাংকিং'),
                      const SizedBox(height: 8),
                      for (int i = 0; i < podium.length; i++) ...[
                        _buildLeaderboardRow(
                          podium[i] as Map<String, dynamic>,
                          i + 1,
                          shipService,
                          isMe: (podium[i]['squadName'] ==
                              mySquad?['squadName']),
                        ).animate().slideX(
                              begin: 0.3,
                              delay: Duration(milliseconds: 80 * i),
                              duration: 400.ms,
                              curve: Curves.easeOutBack,
                            ),
                        const SizedBox(height: 8),
                      ],
                    ],

                    // My squad (if not in top 3)
                    if (mySquad != null && myRank > 3) ...[
                      const SizedBox(height: 8),
                      const _DashedDivider(),
                      const SizedBox(height: 8),
                      _buildLeaderboardRow(
                        mySquad,
                        myRank,
                        shipService,
                        isMe: true,
                      ).animate().slideY(
                            begin: 0.3,
                            duration: 400.ms,
                            curve: Curves.easeOutBack,
                          ),
                    ],

                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),

            // ── BOTTOM BUTTON ─────────────────────────────────
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  // ── HEADER ─────────────────────────────────────────────────
  Widget _buildHeader(String tier, int myRank) {
    final emoji = myRank == 1
        ? '🥇'
        : myRank == 2
            ? '🥈'
            : myRank == 3
                ? '🥉'
                : myRank > 0
                    ? '⚓'
                    : '🏁';

    final message = myRank == 1
        ? 'তুমি চ্যাম্পিয়ন!'
        : myRank <= 3
            ? 'দারুণ করেছ!'
            : myRank > 0
                ? 'চেষ্টা চালিয়ে যাও!'
                : 'সাপ্তাহিক লিগ শেষ';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: const BoxDecoration(
        color: Color(0xFF58CC02),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF3E9100),
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            emoji,
            style: const TextStyle(fontSize: 56),
          ).animate().scale(
                duration: 600.ms,
                curve: Curves.easeOutBack,
                begin: const Offset(0.3, 0.3),
                end: const Offset(1.0, 1.0),
              ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              fontFamily: 'Hind Siliguri',
              shadows: [Shadow(color: Color(0xFF3E9100), offset: Offset(0, 3), blurRadius: 0)],
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
            ),
            child: Text(
              '$tier League • সপ্তাহ শেষ',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── PODIUM VISUAL (3D visual display of top 3) ─────────────
  Widget _buildPodiumVisual(
      List<dynamic> podium, ShipConfigService shipService) {
    if (podium.isEmpty) return const SizedBox.shrink();

    // Sort by rank for visual display
    final List<Map<String, dynamic>> sorted = podium
        .map((e) => e as Map<String, dynamic>)
        .toList()
      ..sort((a, b) => (a['rank'] ?? 9).compareTo(b['rank'] ?? 9));

    // Order: 2nd, 1st, 3rd for visual podium layout
    final visualOrder = <Map<String, dynamic>>[];
    final second = sorted.firstWhere((s) => s['rank'] == 2,
        orElse: () => sorted.length > 1 ? sorted[1] : {});
    final first = sorted.firstWhere((s) => s['rank'] == 1,
        orElse: () => sorted.first);
    final third = sorted.firstWhere((s) => s['rank'] == 3,
        orElse: () => sorted.length > 2 ? sorted[2] : {});
    if (second.isNotEmpty) visualOrder.add(second);
    if (first.isNotEmpty) visualOrder.add(first);
    if (third.isNotEmpty) visualOrder.add(third);

    final podiumHeights = [90.0, 120.0, 70.0]; // 2nd, 1st, 3rd
    final podiumColors = [
      const Color(0xFFB0BEC5),
      const Color(0xFFFFCC00),
      const Color(0xFFFF9800),
    ];
    final podiumShadows = [
      const Color(0xFF78909C),
      const Color(0xFFCC9900),
      const Color(0xFFE65100),
    ];

    return Container(
      height: 220,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(visualOrder.length, (i) {
          final squad = visualOrder[i];
          final shipLevel = squad['shipLevel'] as int? ?? 1;
          final shipUrl = shipService.getImageUrlForLevel(shipLevel);
          final squadName = squad['squadName'] ?? '?';
          final xp = squad['weeklyXP'] ?? 0;
          final rank = squad['rank'] ?? (i + 1);

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Ship image
                CachedNetworkImage(
                  imageUrl: shipUrl,
                  width: i == 1 ? 72 : 56,
                  height: i == 1 ? 72 : 56,
                  fit: BoxFit.contain,
                  errorWidget: (c, u, e) =>
                      Icon(Icons.directions_boat, size: i == 1 ? 52 : 40, color: Colors.grey),
                ).animate().slideY(
                      begin: -0.3,
                      delay: Duration(milliseconds: 100 + i * 80),
                      duration: 500.ms,
                      curve: Curves.easeOutBack,
                    ),
                const SizedBox(height: 4),
                // Squad name
                Text(
                  squadName.length > 12
                      ? '${squadName.substring(0, 10)}...'
                      : squadName,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                    fontFamily: 'Hind Siliguri',
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                // XP chip
                Container(
                  margin: const EdgeInsets.only(top: 2, bottom: 4),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF58CC02),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$xp XP',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // Podium block
                Container(
                  height: podiumHeights[i],
                  decoration: BoxDecoration(
                    color: podiumColors[i],
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(8),
                      topRight: Radius.circular(8),
                    ),
                    border: Border.all(
                      color: podiumShadows[i],
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: podiumShadows[i],
                        offset: const Offset(0, 5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      rank == 1 ? '🥇' : rank == 2 ? '🥈' : '🥉',
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                ).animate().slideY(
                      begin: 1.0,
                      delay: Duration(milliseconds: 200 + i * 80),
                      duration: 500.ms,
                      curve: Curves.easeOutBack,
                    ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ── LEADERBOARD ROW ─────────────────────────────────────────
  Widget _buildLeaderboardRow(
    Map<String, dynamic> squad,
    int rank,
    ShipConfigService shipService, {
    bool isMe = false,
  }) {
    final shipLevel = squad['shipLevel'] as int? ?? 1;
    final shipUrl = shipService.getImageUrlForLevel(shipLevel);
    final squadName = squad['squadName'] ?? 'Unknown';
    final xp = squad['weeklyXP'] ?? 0;
    final shipConfig = shipService.getShipByLevel(shipLevel);
    final shipName = shipConfig?.name ?? 'ডিঙি নৌকা';

    final Color cardColor = isMe ? const Color(0xFFEBFAD6) : Colors.white;
    final Color borderColor =
        isMe ? const Color(0xFF58CC02) : const Color(0xFFE5E5E5);
    final Color shadowColor =
        isMe ? const Color(0xFF3E9100) : const Color(0xFFCCCCCC);

    final String rankEmoji = rank == 1
        ? '🥇'
        : rank == 2
            ? '🥈'
            : rank == 3
                ? '🥉'
                : '#$rank';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: isMe ? 2.5 : 2),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            offset: const Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          // Rank
          SizedBox(
            width: 44,
            child: Text(
              rankEmoji,
              style: TextStyle(
                fontSize: rank <= 3 ? 24 : 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF333333),
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 12),

          // Ship image
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F0F0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedNetworkImage(
                imageUrl: shipUrl,
                fit: BoxFit.contain,
                errorWidget: (c, u, e) =>
                    const Icon(Icons.directions_boat, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Squad info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        squadName,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isMe
                              ? const Color(0xFF3E9100)
                              : const Color(0xFF333333),
                          fontFamily: 'Hind Siliguri',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isMe)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF58CC02),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'তুমি',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    // Ship name
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F0F0),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: const Color(0xFFDDDDDD), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('⚓ ', style: TextStyle(fontSize: 10)),
                          Text(
                            shipName,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF666666),
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Hind Siliguri',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // XP
                    Text(
                      '⚡ $xp XP',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isMe
                            ? const Color(0xFF58CC02)
                            : const Color(0xFFFF9600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── SECTION TITLE ───────────────────────────────────────────
  Widget _buildSectionTitle(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w900,
          color: Color(0xFF333333),
          fontFamily: 'Hind Siliguri',
        ),
      ),
    );
  }

  // ── BOTTOM BUTTON ───────────────────────────────────────────
  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE5E5E5), width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Hint text
          const Text(
            'নতুন সপ্তাহ শুরু করতে নিচের বাটনে চাপো',
            style: TextStyle(
              color: Color(0xFF999999),
              fontSize: 13,
              fontFamily: 'Hind Siliguri',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          // 3D Duolingo-style button
          GestureDetector(
            onTap: _isLoading ? null : _onContinue,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                color: _isLoading
                    ? const Color(0xFF88BB44)
                    : const Color(0xFF58CC02),
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: const Color(0xFF3E9100), width: 2),
                boxShadow: _isLoading
                    ? []
                    : const [
                        BoxShadow(
                          color: Color(0xFF3E9100),
                          offset: Offset(0, 5),
                          blurRadius: 0,
                        ),
                      ],
              ),
              child: Center(
                child: _isLoading
                    ? const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      )
                    : const Text(
                        'নতুন সপ্তাহ শুরু করো! 🚢',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Hind Siliguri',
                          shadows: [
                            Shadow(
                              color: Color(0xFF3E9100),
                              offset: Offset(0, 2),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── DASHED DIVIDER ──────────────────────────────────────────
class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        30,
        (i) => Expanded(
          child: Container(
            height: 1.5,
            color: i.isEven ? const Color(0xFFDDDDDD) : Colors.transparent,
          ),
        ),
      ),
    );
  }
}
