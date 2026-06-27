import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../logic/squad_provider.dart';
import '../services/remote_config_service.dart';
import '../services/ship_config_service.dart';
import '../data/models/squad_model.dart';
import 'dart:math' as math;
import '../logic/auth/auth_provider.dart';
import 'widgets/league_result_modal.dart' show LeagueResultScreen;

class OceanRaceScreen extends StatefulWidget {
  final String squadId;
  const OceanRaceScreen({super.key, required this.squadId});

  @override
  State<OceanRaceScreen> createState() => _OceanRaceScreenState();
}

class _OceanRaceScreenState extends State<OceanRaceScreen> with SingleTickerProviderStateMixin {
  late AnimationController _waterScrollController;
  final TransformationController _transformationController = TransformationController();

  static const double mapWidth = 3000;
  static const double mapHeight = 6000;

  Future<List<ui.Image>>? _imagesFuture;
  // _isSyncingShip removed — ship upgrades handled in level_play_screen.dart WriteBatch
  bool _showResultModal = false;
  Map<String, dynamic>? _resultData;

  @override
  void initState() {
    super.initState();
    _waterScrollController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final squadProvider = Provider.of<SquadProvider>(context, listen: false);
      final user = authProvider.currentUser;

      if (user != null && squadProvider.mySquad == null) {
        await squadProvider.initialize(
          uid: user.uid,
          squadId: widget.squadId,
          leagueId: user.currentLeagueId,
        );
      }
      
      if (user != null && user.lastLeagueResult != null) {
        if (user.lastLeagueResult!['seen'] == false) {
          setState(() {
            _showResultModal = true;
            _resultData = user.lastLeagueResult;
          });
        }
      }
      
      if (mounted) {
        _focusOnMyShip();
        final rc = Provider.of<RemoteConfigService>(context, listen: false);
        setState(() {
          _imagesFuture = Future.wait([
            _loadUiImage(rc.oceanNormalWaveUrl),
            _loadUiImage(rc.oceanDiagonalWaveUrl),
          ]);
        });
      }
    });
  }

  Future<ui.Image> _loadUiImage(String url) async {
    final ImageStream stream = CachedNetworkImageProvider(url).resolve(ImageConfiguration.empty);
    final Completer<ui.Image> completer = Completer();
    ImageStreamListener? listener;
    listener = ImageStreamListener((ImageInfo info, bool synchronousCall) {
      completer.complete(info.image);
      stream.removeListener(listener!);
    }, onError: (e, stack) {
      completer.completeError(e);
      stream.removeListener(listener!);
    });
    stream.addListener(listener);
    return completer.future;
  }

  @override
  void dispose() {
    _waterScrollController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  void _focusOnMyShip() {
    final squadProvider = Provider.of<SquadProvider>(context, listen: false);
    final league = squadProvider.league;
    final sorted = squadProvider.sortedSquads;
    final mySquad = squadProvider.mySquad;

    LeagueSquadEntry? mySquadData;
    if (league != null && sorted.isNotEmpty) {
      final myIndex = sorted.indexWhere((s) => s.squadId == widget.squadId);
      if (myIndex != -1) {
        mySquadData = sorted[myIndex];
      }
    }
    
    if (mySquadData == null && mySquad != null) {
      mySquadData = LeagueSquadEntry(
        squadId: mySquad.squadId,
        squadName: mySquad.squadName,
        emblemId: mySquad.emblemId,
        weeklyXP: mySquad.weeklyXP,
        totalLifetimeXP: mySquad.totalLifetimeXP,
        memberStages: mySquad.memberStages,
        memberProfiles: mySquad.memberProfiles,
        shipUrl: mySquad.shipUrl,
      );
    }

    mySquadData ??= LeagueSquadEntry(
      squadId: widget.squadId,
      squadName: mySquad?.squadName ?? 'My Squad',
      emblemId: mySquad?.emblemId ?? 0,
      weeklyXP: mySquad?.weeklyXP ?? 0,
      totalLifetimeXP: mySquad?.totalLifetimeXP ?? 0,
      memberStages: mySquad?.memberStages ?? <int>[],
      memberProfiles: mySquad?.memberProfiles ?? <String>[],
      shipUrl: mySquad?.shipUrl ?? '',
    );

    final Size screenSize = MediaQuery.of(context).size;
    
    final double minMapScale = math.max(
      screenSize.width / mapWidth,
      screenSize.height / mapHeight,
    );
    
    final double targetScale = math.max(minMapScale, screenSize.width / 1500);

    int calculatedZone = 10;
    if (league != null && sorted.isNotEmpty) {
      final int myIndex = sorted.indexWhere((s) => s.squadId == widget.squadId);
      if (myIndex != -1) {
        calculatedZone = myIndex + 1;
      }
    } else {
      calculatedZone = 1;
    }

    // Ship sync removed from here — ship upgrades are now handled
    // atomically in level_play_screen.dart WriteBatch. No race condition.

    final double ratio = ((10.0 - calculatedZone) / 9.0).clamp(0.0, 1.0);
    final double shipY = mapHeight - 600 - (ratio * (mapHeight - 1600));
    const double shipX = mapWidth / 2;

    final double cx = shipX * targetScale - screenSize.width / 2;
    final double cy = shipY * targetScale - screenSize.height / 2;

    _transformationController.value = Matrix4.identity()
      ..translate(-cx, -cy)
      ..scale(targetScale);
  }


  @override
  Widget build(BuildContext context) {
    final rc = Provider.of<RemoteConfigService>(context);

    return Scaffold(
      backgroundColor: const Color(0xFF4AC4E6),
      body: Stack(
        children: [
          if (_imagesFuture != null)
            FutureBuilder<List<ui.Image>>(
              future: _imagesFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Container(color: const Color(0xFF4AC4E6));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final double minMapScale = math.max(
                  MediaQuery.of(context).size.width / mapWidth,
                  MediaQuery.of(context).size.height / mapHeight,
                );

                return InteractiveViewer(
                  transformationController: _transformationController,
                  constrained: false,
                  boundaryMargin: EdgeInsets.zero,
                  minScale: minMapScale,
                  maxScale: 2.0,
                  child: SizedBox(
                    width: mapWidth,
                    height: mapHeight,
                    child: Stack(
                      children: [
                        AnimatedBuilder(
                          animation: _waterScrollController,
                          builder: (context, child) {
                            return CustomPaint(
                              size: const Size(mapWidth, mapHeight),
                              painter: OceanShaderPainter(
                                baseWave: snapshot.data![0],
                                diagonalWave: snapshot.data![1],
                                animationValue: _waterScrollController.value,
                              ),
                            );
                          },
                        ),
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 800,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFE4C580), Color(0x00E4C580)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 20,
                          left: mapWidth / 2 - 750,
                          child: CachedNetworkImage(
                            imageUrl: rc.oceanIslandUrl,
                            width: 1500,
                            fit: BoxFit.contain,
                            errorWidget: (c,u,e) => const Icon(Icons.terrain, size: 800),
                          ),
                        ),
                        ...List.generate(10, (index) {
                          final int zoneVal = 10 - index;
                          final double ratio = index / 9.0;
                          final double markerY = mapHeight - 600 - (ratio * (mapHeight - 1600));

                          return Positioned(
                            top: markerY + 100,
                            left: 0,
                            right: 0,
                            child: Align(
                              alignment: Alignment.center,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(40),
                                  border: Border.all(color: Colors.white38, width: 4),
                                ),
                                child: Text(
                                  'Zone $zoneVal',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 60,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        Consumer<SquadProvider>(
                          builder: (context, squadProvider, child) {
                            final league = squadProvider.league;
                            final mySquad = squadProvider.mySquad;
                            final sorted = squadProvider.sortedSquads;

                            List<LeagueSquadEntry> squadsToRender = [];
                            if (league != null && sorted.isNotEmpty) {
                              squadsToRender = List.from(sorted);
                              
                              if (mySquad != null && !squadsToRender.any((s) => s.squadId == mySquad.squadId)) {
                                squadsToRender.add(
                                  LeagueSquadEntry(
                                    squadId: mySquad.squadId,
                                    squadName: mySquad.squadName,
                                    emblemId: mySquad.emblemId,
                                    weeklyXP: mySquad.weeklyXP,
                                    totalLifetimeXP: mySquad.totalLifetimeXP,
                                    memberStages: mySquad.memberStages,
                                    memberProfiles: mySquad.memberProfiles,
                                    shipUrl: mySquad.shipUrl,
                                  )
                                );
                              }
                            } else if (mySquad != null) {
                              squadsToRender = [
                                LeagueSquadEntry(
                                  squadId: mySquad.squadId,
                                  squadName: mySquad.squadName,
                                  emblemId: mySquad.emblemId,
                                  weeklyXP: mySquad.weeklyXP,
                                  totalLifetimeXP: mySquad.totalLifetimeXP,
                                  memberStages: mySquad.memberStages,
                                  memberProfiles: mySquad.memberProfiles,
                                  shipUrl: mySquad.shipUrl,
                                )
                              ];
                            }

                            if (squadsToRender.isEmpty) {
                              squadsToRender = [
                                LeagueSquadEntry(
                                  squadId: widget.squadId,
                                  squadName: mySquad?.squadName ?? 'My Squad',
                                  emblemId: mySquad?.emblemId ?? 0,
                                  weeklyXP: mySquad?.weeklyXP ?? 0,
                                  totalLifetimeXP: mySquad?.totalLifetimeXP ?? 0,
                                  memberStages: mySquad?.memberStages ?? <int>[],
                                  memberProfiles: mySquad?.memberProfiles ?? <String>[],
                                  shipUrl: mySquad?.shipUrl ?? '',
                                )
                              ];
                            }

                            squadsToRender.sort((a, b) => b.weeklyXP.compareTo(a.weeklyXP));

                            return SizedBox(
                              width: mapWidth,
                              height: mapHeight,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: squadsToRender.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final squadData = entry.value;

                                  final int calculatedZone = index + 1;
                                  final double ratio = ((10.0 - calculatedZone) / 9.0).clamp(0.0, 1.0);
                                  final double shipY = mapHeight - 600 - (ratio * (mapHeight - 1600));
                                  
                                  final double offsetFromCenter = (index % 2 == 0 ? -1 : 1) * (200.0 + (index * 80.0));
                                  final double shipX = (mapWidth / 2) + offsetFromCenter;

                                  final bool isMe = squadData.squadId == widget.squadId;

                                  // Resolve ship image URL from shipLevel (integer) via ShipConfigService
                                  // URL never stored in Firestore — resolved client-side from Hive-cached JSON
                                  final shipService = context.read<ShipConfigService>();
                                  final shipLevel = squadData.shipLevel > 0 ? squadData.shipLevel : 1;
                                  final shipImageUrl = shipService.getImageUrlForLevel(shipLevel);
                                  final shipConfig = shipService.getShipByLevel(shipLevel);
                                  final shipName = shipConfig?.name ?? 'ডিঙি নৌকা';

                                  return Positioned(
                                    top: shipY,
                                    left: shipX - 280,
                                    child: SizedBox(
                                      width: 560,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // ── Duolingo 3D Label Card ────────────────
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                            decoration: BoxDecoration(
                                              color: isMe
                                                  ? const Color(0xFF58CC02)
                                                  : Colors.white,
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(
                                                color: isMe
                                                    ? const Color(0xFF3E9100)
                                                    : const Color(0xFFDDDDDD),
                                                width: isMe ? 5 : 4,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: isMe
                                                      ? const Color(0xFF3E9100)
                                                      : const Color(0xFFAAAAAA),
                                                  offset: const Offset(0, 6),
                                                  blurRadius: 0,
                                                ),
                                              ],
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                // Squad name row
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        squadData.squadName,
                                                        style: TextStyle(
                                                          color: isMe ? Colors.white : const Color(0xFF333333),
                                                          fontWeight: FontWeight.w900,
                                                          fontSize: 38,
                                                          fontFamily: 'Hind Siliguri',
                                                          shadows: isMe
                                                              ? const [Shadow(color: Color(0xFF3E9100), offset: Offset(0, 2))]
                                                              : null,
                                                        ),
                                                        textAlign: TextAlign.center,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    if (isMe) ...[
                                                      const SizedBox(width: 10),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                        decoration: BoxDecoration(
                                                          color: Colors.white,
                                                          borderRadius: BorderRadius.circular(12),
                                                        ),
                                                        child: const Text(
                                                          'তুমি',
                                                          style: TextStyle(
                                                            color: Color(0xFF58CC02),
                                                            fontSize: 22,
                                                            fontWeight: FontWeight.bold,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                // Boat name + XP row
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    // Boat name chip
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                                      decoration: BoxDecoration(
                                                        color: isMe
                                                            ? Colors.white.withValues(alpha: 0.25)
                                                            : const Color(0xFFF0F0F0),
                                                        borderRadius: BorderRadius.circular(14),
                                                        border: Border.all(
                                                          color: isMe
                                                              ? Colors.white.withValues(alpha: 0.5)
                                                              : const Color(0xFFDDDDDD),
                                                          width: 2,
                                                        ),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          const Text(
                                                            '⚓',
                                                            style: TextStyle(fontSize: 22),
                                                          ),
                                                          const SizedBox(width: 6),
                                                          Text(
                                                            shipName,
                                                            style: TextStyle(
                                                              color: isMe ? Colors.white : const Color(0xFF555555),
                                                              fontSize: 24,
                                                              fontWeight: FontWeight.bold,
                                                              fontFamily: 'Hind Siliguri',
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 14),
                                                    // XP chip
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                                      decoration: BoxDecoration(
                                                        color: isMe
                                                            ? Colors.white.withValues(alpha: 0.25)
                                                            : const Color(0xFFFFF3E0),
                                                        borderRadius: BorderRadius.circular(14),
                                                        border: Border.all(
                                                          color: isMe
                                                              ? Colors.white.withValues(alpha: 0.5)
                                                              : const Color(0xFFFFCC00),
                                                          width: 2,
                                                        ),
                                                      ),
                                                      child: Text(
                                                        '⚡ ${squadData.weeklyXP} XP',
                                                        style: TextStyle(
                                                          color: isMe ? Colors.white : const Color(0xFFFF9600),
                                                          fontSize: 24,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          // ── Ship Image ──────────────────────────
                                          if (shipImageUrl.isNotEmpty)
                                            CachedNetworkImage(
                                              imageUrl: shipImageUrl,
                                              width: 420,
                                              height: 420,
                                              fit: BoxFit.contain,
                                              errorWidget: (c, u, e) => Container(
                                                color: Colors.red.withValues(alpha: 0.3),
                                                padding: const EdgeInsets.all(8),
                                                child: const Icon(Icons.directions_boat, color: Colors.white, size: 120),
                                              ),
                                            )
                                          else
                                            const SizedBox(
                                              width: 420, height: 420,
                                              child: Center(child: CircularProgressIndicator(color: Colors.white)),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );

                                }).toList(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }
            )
          else
             const Center(child: CircularProgressIndicator()),

          if (_showResultModal && _resultData != null)
            Positioned.fill(
              child: LeagueResultScreen(
                resultData: _resultData!,
                onContinue: () {
                  setState(() {
                    _showResultModal = false;
                    _resultData = null;
                  });
                  // Refresh league after new week starts
                  final sp = Provider.of<SquadProvider>(context, listen: false);
                  sp.refreshLeagueOnce();
                  _focusOnMyShip();
                },
              ),
            ),

          Positioned(
            top: 40,
            left: 20,
            child: InkWell(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
                ),
                child: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
              ),
            ),
          ),
          // Pull-to-refresh: tap to reload league data (cost = 1 read)
          Positioned(
            top: 40,
            right: 20,
            child: Consumer<SquadProvider>(
              builder: (context, sp, _) {
                return GestureDetector(
                  onTap: sp.isRefreshingLeague ? null : () => sp.refreshLeagueOnce(),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
                    ),
                    child: sp.isRefreshingLeague
                        ? const SizedBox(
                            width: 24, height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF58CC02)),
                          )
                        : const Icon(Icons.refresh_rounded, color: Color(0xFF58CC02)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class OceanShaderPainter extends CustomPainter {
  final ui.Image baseWave;
  final ui.Image diagonalWave;
  final double animationValue;

  OceanShaderPainter({
    required this.baseWave,
    required this.diagonalWave,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Top to Bottom flow
    final baseTranslateY = animationValue * baseWave.height;
    
    // Base wave scaled down significantly for tighter ripples
    final baseMatrix = Matrix4.identity()
      ..scale(0.15)
      ..translate(0.0, baseTranslateY / 0.15); 

    final basePaint = Paint()
      ..shader = ImageShader(baseWave, TileMode.repeated, TileMode.repeated, baseMatrix.storage);
    
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), basePaint);

    // Diagonal wave scaled down significantly for tighter ripples, moving slower and diagonally!
    final diagTranslate = animationValue * diagonalWave.height * 0.5;
    final diagMatrix = Matrix4.identity()
      ..scale(0.2)
      ..translate(diagTranslate / 0.2, diagTranslate / 0.2);

    final diagPaint = Paint()
      ..shader = ImageShader(diagonalWave, TileMode.repeated, TileMode.repeated, diagMatrix.storage)
      ..blendMode = BlendMode.overlay;

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), diagPaint);
  }

  @override
  bool shouldRepaint(covariant OceanShaderPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}


