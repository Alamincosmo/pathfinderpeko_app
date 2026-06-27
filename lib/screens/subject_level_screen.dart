import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/subject_models.dart';
import '../logic/auth/auth_provider.dart';
import '../services/remote_config_service.dart';
import '../services/asset_sync_service.dart';
import 'level_play_screen.dart';

import 'package:http/http.dart' as http;

// ═══════════════════════════════════════════════════════════════════════════════
// DARK THEME CONSTANTS
// ═══════════════════════════════════════════════════════════════════════════════
class _LevelColors {
  static const Color bgDeep       = Color(0xFFF7F7F7); // Polar white/light gray
  static const Color bgCard       = Color(0xFFFFFFFF); // Snow white
  static const Color textPrimary  = Color(0xFF4B4B4B); // Eel text color
  static const Color textSecondary= Color(0xFF777777); // Wolf text color
  static const Color textMuted    = Color(0xFF888888);
}

// ─── Subject Level Screen ────────────────────────────────────────────────────
class SubjectLevelScreen extends StatefulWidget {
  final String subjectId;   // e.g. "Physics", "Chemistry"
  final String subjectDisplayName; // e.g. "পদার্থবিজ্ঞান"
  final Color subjectColor;

  const SubjectLevelScreen({
    super.key,
    required this.subjectId,
    required this.subjectDisplayName,
    this.subjectColor = const Color(0xFF58CC02),
  });

  @override
  State<SubjectLevelScreen> createState() => _SubjectLevelScreenState();
}

class _SubjectLevelScreenState extends State<SubjectLevelScreen>
    with TickerProviderStateMixin {
  List<UnitModel> _units = [];
  bool _isLoading = true;
  String? _error;

  // Dynamic TopBar state
  String _dynamicTopBarTitle = '';
  Color _dynamicTopBarColor = const Color(0xFF58CC02);
  bool _showDynamicTitle = false;

  final ScrollController _scrollController = ScrollController();

  // GlobalKeys for each unit header so we can detect scroll positions
  final List<GlobalKey> _unitKeys = [];

  @override
  void initState() {
    super.initState();
    _dynamicTopBarColor = widget.subjectColor;
    _loadSubjectData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSubjectData() async {
    try {
      final remoteConfigService = context.read<RemoteConfigService>();
      final subjectMeta = remoteConfigService.getSubject(widget.subjectId);
      final localPath = subjectMeta != null 
          ? AssetSyncService.instance.getLocalJsonPathSync(subjectMeta) 
          : null;

      String jsonString;
      
      if (localPath != null) {
        jsonString = await File(localPath).readAsString();
      } else {
        final url = remoteConfigService.getSubjectDataUrl(widget.subjectId);
        final response = await http.get(Uri.parse(url));
        if (response.statusCode != 200) {
          throw Exception('Failed to load data from GitHub (${response.statusCode})');
        }
        jsonString = utf8.decode(response.bodyBytes);
      }

      final List<dynamic> rawData = json.decode(jsonString);

      final units = rawData
          .map((u) => UnitModel.fromMap(u as Map<String, dynamic>))
          .toList();
      units.sort((a, b) => a.order.compareTo(b.order));

      // Unlock logic: first level of first unit always unlocked,
      // each subsequent level unlocks after previous is completed
      // For now, unlock first 2 levels as demo
      _applyUnlockLogic(units);

      if (!mounted) return;
      setState(() {
        _units = units;
        _unitKeys.clear();
        for (var _ in units) {
          _unitKeys.add(GlobalKey());
        }
        _isLoading = false;
        if (units.isNotEmpty) {
          _dynamicTopBarTitle = units.first.name;
          _dynamicTopBarColor = units.first.color;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'ডেটা লোড করতে সমস্যা হয়েছে: $e';
        _isLoading = false;
      });
    }
  }

  void _applyUnlockLogic(List<UnitModel> units) {
    bool previousCompleted = true; // First level is always unlocked
    final user = context.read<AuthProvider>().currentUser;
    final completedLevels = user?.completedLevels ?? [];

    for (final unit in units) {
      for (int i = 0; i < unit.levels.length; i++) {
        final level = unit.levels[i];
        
        // Set completed state from user's progress
        level.isCompleted = completedLevels.contains(level.id);

        if (previousCompleted) {
          level.isUnlocked = true;
        } else {
          level.isUnlocked = false;
        }

        // Update previousCompleted for the next level
        previousCompleted = level.isCompleted;
      }
    }
  }

  // ── Scroll listener — update dynamic TopBar ──────────────────────────────
  void _onScroll() {
    if (!mounted) return;
    const topBarHeight = 72.0;

    for (int i = _unitKeys.length - 1; i >= 0; i--) {
      final key = _unitKeys[i];
      final ctx = key.currentContext;
      if (ctx == null) continue;

      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null) continue;

      final pos = box.localToGlobal(Offset.zero);
      if (pos.dy <= topBarHeight + 10) {
        // This unit header has scrolled behind the TopBar
        if (_dynamicTopBarTitle != _units[i].name ||
            _dynamicTopBarColor != _units[i].color) {
          setState(() {
            _dynamicTopBarTitle = _units[i].name;
            _dynamicTopBarColor = _units[i].color;
            _showDynamicTitle = true;
          });
        }
        return;
      }
    }

    // If scrolled back to top, show subject name
    if (_showDynamicTitle || _dynamicTopBarTitle != widget.subjectDisplayName) {
      setState(() {
        _showDynamicTitle = false;
        _dynamicTopBarTitle = widget.subjectDisplayName;
        if (_units.isNotEmpty) {
          _dynamicTopBarColor = _units.first.color;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final hearts = user?.hearts ?? 5;
    final weeklyXP = user?.weeklyXP ?? 0;

    final remoteConfigService = context.watch<RemoteConfigService>();

    return Scaffold(
      backgroundColor: _LevelColors.bgDeep,
      body: Column(
        children: [
          // ─── Sticky TopBar ─────────────────────────────────────────────
          _TopBar(
            subjectId: widget.subjectId,
            displayTitle: _showDynamicTitle
                ? _dynamicTopBarTitle
                : widget.subjectDisplayName,
            backgroundColor: _dynamicTopBarColor,
            hearts: hearts,
            xp: weeklyXP,
            showDynamic: _showDynamicTitle,
            pekoCoinUrl: remoteConfigService.pekoCoinUrl,
          ),

          // ─── Content ───────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : _error != null
                    ? _buildErrorState()
                    : _buildUnitList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            color: widget.subjectColor,
            strokeWidth: 3,
          ),
          const SizedBox(height: 16),
          const Text(
            'লোড হচ্ছে...',
            style: TextStyle(
              color: _LevelColors.textSecondary,
              fontSize: 14,
              fontFamily: 'Hind Siliguri',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 64, 
                color: Colors.redAccent.withValues(alpha: 0.8)),
            const SizedBox(height: 16),
            Text(
              _error ?? 'কিছু একটা সমস্যা হয়েছে',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.redAccent,
                fontFamily: 'Hind Siliguri',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadSubjectData,
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.subjectColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('আবার চেষ্টা করুন',
                  style: TextStyle(fontFamily: 'Hind Siliguri')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnitList() {
    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 10)),
        for (int unitIndex = 0; unitIndex < _units.length; unitIndex++) ...[
          // Unit Header (appears at the top of the unit section)
          SliverToBoxAdapter(
            child: _UnitHeader(
              key: _unitKeys[unitIndex],
              unit: _units[unitIndex],
              sectionNumber: unitIndex + 1,
            ),
          ),
          // _LevelPath goes below the header
          SliverToBoxAdapter(
            child: _LevelPath(
              unit: _units[unitIndex],
              onLevelTap: (level) => _onLevelTap(level, _units[unitIndex]),
            ),
          ),
        ],
        // Bottom padding
        const SliverToBoxAdapter(child: SizedBox(height: 80)),
      ],
    );
  }

  void _onLevelTap(LevelModel level, UnitModel unit) {
    if (!level.isUnlocked) {
      // Show locked snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.lock_rounded, 
                  color: _LevelColors.textMuted, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'আগের লেভেল শেষ করো!',
                  style: TextStyle(fontFamily: 'Hind Siliguri'),
                ),
              ),
            ],
          ),
          backgroundColor: _LevelColors.bgCard,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LevelPlayScreen(level: level),
      ),
    ).then((completed) {
      if (completed == true) {
        setState(() {
          // Re-evaluate unlock status
          _applyUnlockLogic(_units);
        });
      }
    });
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TopBar — Solid Dynamic Color matching active unit
// ═══════════════════════════════════════════════════════════════════════════════
class _TopBar extends StatelessWidget {
  final String subjectId;
  final String displayTitle;
  final Color backgroundColor;
  final int hearts;
  final int xp;
  final bool showDynamic;
  final String? pekoCoinUrl;

  const _TopBar({
    required this.subjectId,
    required this.displayTitle,
    required this.backgroundColor,
    required this.hearts,
    required this.xp,
    required this.showDynamic,
    this.pekoCoinUrl,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      color: backgroundColor,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 72,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                // Back button
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new,
                        color: Colors.white, size: 18),
                  ),
                ),
                const SizedBox(width: 12),

                // Subject name / Dynamic unit title
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: showDynamic
                        ? Column(
                            key: const ValueKey('dynamic'),
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                subjectId.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                displayTitle,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Hind Siliguri',
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          )
                        : Text(
                            key: const ValueKey('subject'),
                            displayTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Hind Siliguri',
                            ),
                          ),
                  ),
                ),

                // Stats row: XP + Hearts
                _StatChip(
                  icon: Icons.star_rounded,
                  iconColor: const Color(0xFF58CC02), // Match coin color
                  textColor: const Color(0xFF58CC02), // Green color for psychological association
                  value: '$xp',
                  imageUrl: pekoCoinUrl,
                ),
                const SizedBox(width: 6),
                _StatChip(
                  icon: Icons.favorite_rounded,
                  iconColor: const Color(0xFFFF4B4B),
                  value: '$hearts',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String? imageUrl;
  final Color? textColor;

  const _StatChip({
    required this.icon,
    required this.iconColor,
    required this.value,
    this.imageUrl,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final bool isCoin = imageUrl != null && imageUrl!.isNotEmpty;

    return Container(
      padding: EdgeInsets.only(
        left: isCoin ? 4 : 10,
        right: 12,
        top: 4,
        bottom: 4,
      ),
      decoration: BoxDecoration(
        color: isCoin 
            ? const Color(0xFFFFF7D6) // Light golden background
            : Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isCoin 
              ? const Color(0xFFFFD700) 
              : Colors.white.withValues(alpha: 0.3),
          width: isCoin ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCoin)
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              child: CachedNetworkImage(
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => Icon(icon, color: iconColor, size: 24),
              ),
            )
          else
            Icon(icon, color: iconColor, size: 16),
          SizedBox(width: isCoin ? 6 : 4),
          Text(
            value,
            style: TextStyle(
              color: isCoin ? const Color(0xFFB8860B) : (textColor ?? Colors.white), // Dark GoldenRod if coin
              fontSize: isCoin ? 15 : 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _UnitHeader extends StatelessWidget {
  final UnitModel unit;
  final int sectionNumber;

  const _UnitHeader({
    super.key,
    required this.unit,
    required this.sectionNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: _LevelColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unit.color.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: unit.color.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            // Left color stripe
            Container(
              width: 5,
              height: 90,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    unit.color,
                    unit.color.withValues(alpha: 0.5),
                  ],
                ),
              ),
            ),

            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: unit.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: unit.color.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'সেকশন $sectionNumber',
                        style: TextStyle(
                          color: unit.color,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          fontFamily: 'Hind Siliguri',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      unit.name,
                      style: const TextStyle(
                        color: _LevelColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Hind Siliguri',
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${unit.levels.length}টি লেভেল',
                      style: const TextStyle(
                        color: _LevelColors.textSecondary,
                        fontSize: 13,
                        fontFamily: 'Hind Siliguri',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Book icon
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: unit.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: unit.color.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: Icon(Icons.menu_book_rounded,
                    color: unit.color, size: 24),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Level Path — Dark Themed Winding Path
// ═══════════════════════════════════════════════════════════════════════════════
class _LevelPath extends StatelessWidget {
  final UnitModel unit;
  final Function(LevelModel) onLevelTap;

  const _LevelPath({required this.unit, required this.onLevelTap});

  @override
  Widget build(BuildContext context) {
    const nodeSize = 64.0;
    const horizontalPad = 40.0;
    final screenW = MediaQuery.of(context).size.width;

    // Left/center/right X positions for alternating path
    const leftX = horizontalPad;
    final centerX = (screenW - nodeSize) / 2;
    final rightX = screenW - horizontalPad - nodeSize;

    // Pattern: right → center → left → center (matching image layout)
    final xPositions = [
      rightX,
      centerX,
      leftX,
      centerX,
    ];

    return SizedBox(
      height: unit.levels.length * 120.0 + 40,
      child: Stack(
        children: [
          // Draw connecting dotted line between nodes
          CustomPaint(
            size: Size(screenW, unit.levels.length * 120.0 + 40),
            painter: _PathLinePainter(
              levels: unit.levels,
              xPositions: xPositions,
              nodeSize: nodeSize,
              unitColor: unit.color,
            ),
          ),

          // Level nodes
          for (int i = 0; i < unit.levels.length; i++)
            Positioned(
              left: xPositions[i % xPositions.length],
              top: 20 + i * 120.0,
              child: _LevelNode(
                level: unit.levels[i],
                unitColor: unit.color,
                size: nodeSize,
                onTap: () => onLevelTap(unit.levels[i]),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Level Node — Light Themed 3D Circle Node
// ═══════════════════════════════════════════════════════════════════════════════
class _LevelNode extends StatefulWidget {
  final LevelModel level;
  final Color unitColor;
  final double size;
  final VoidCallback onTap;

  const _LevelNode({
    required this.level,
    required this.unitColor,
    required this.size,
    required this.onTap,
  });

  @override
  State<_LevelNode> createState() => _LevelNodeState();
}

class _LevelNodeState extends State<_LevelNode>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Pulse only if this is the active (first unlocked, not completed) level
    if (widget.level.isUnlocked && !widget.level.isCompleted) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = !widget.level.isUnlocked;
    final isCompleted = widget.level.isCompleted;
    final isActive = !isLocked && !isCompleted;

    final effectiveSize = widget.size;

    final bgColor = isLocked
        ? const Color(0xFFE5E5E5)
        : widget.unitColor;

    return GestureDetector(
      onTap: widget.onTap,
      child: Column(
        children: [
          // The circle node with 3D design
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: isActive ? _pulseAnimation.value : 1.0,
                child: child,
              );
            },
            child: SizedBox(
              width: widget.size + 16,
              height: widget.size + 16,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Pulse Ring (Active node only)
                  if (isActive)
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, _) {
                        return Container(
                          width: effectiveSize + 14,
                          height: effectiveSize + 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: widget.unitColor.withValues(
                                alpha: 0.15 + (_pulseAnimation.value - 1.0) * 3,
                              ),
                              width: 3,
                            ),
                          ),
                        );
                      },
                    ),

                  // Main Node Circle
                  Container(
                    width: effectiveSize,
                    height: effectiveSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: bgColor,
                      border: Border.all(
                        color: isLocked
                            ? const Color(0xFFCDD1D9)
                            : _darken(widget.unitColor, 0.05),
                        width: 2,
                      ),
                      boxShadow: [
                        // 3D bottom press shadow
                        BoxShadow(
                          color: isLocked
                              ? const Color(0xFFB0B5BF)
                              : _darken(widget.unitColor, 0.25),
                          blurRadius: 0,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Top highlight for 3D effect
                        if (!isLocked)
                          Positioned(
                            top: effectiveSize * 0.1,
                            left: effectiveSize * 0.15,
                            child: Container(
                              width: effectiveSize * 0.25,
                              height: effectiveSize * 0.15,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                          ),

                        // Icon
                        isLocked
                            ? const Icon(Icons.lock_rounded,
                                color: Color(0xFFAFAFAF), size: 30)
                            : isCompleted
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 34)
                                : const Icon(Icons.star_rounded,
                                    color: Colors.white, size: 34),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Level Title
          SizedBox(
            width: widget.size + 30,
            child: Text(
              widget.level.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isLocked
                    ? const Color(0xFFAFAFAF)
                    : const Color(0xFF4B4B4B),
                fontFamily: 'Hind Siliguri',
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _darken(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Path Line Painter — Light Theme Winding Road
// ═══════════════════════════════════════════════════════════════════════════════
class _PathLinePainter extends CustomPainter {
  final List<LevelModel> levels;
  final List<double> xPositions;
  final double nodeSize;
  final Color unitColor;

  _PathLinePainter({
    required this.levels,
    required this.xPositions,
    required this.nodeSize,
    required this.unitColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final roadPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = Colors.white;

    for (int i = 0; i < levels.length - 1; i++) {
      final x1 = xPositions[i % xPositions.length] + nodeSize / 2;
      final y1 = 20 + i * 120.0 + nodeSize / 2;
      final x2 = xPositions[(i + 1) % xPositions.length] + nodeSize / 2;
      final y2 = 20 + (i + 1) * 120.0 + nodeSize / 2;

      final isNextUnlocked = levels[i + 1].isUnlocked;

      final path = Path();
      path.moveTo(x1, y1);
      path.cubicTo(
        x1,
        y1 + 60.0,
        x2,
        y2 - 60.0,
        x2,
        y2,
      );

      if (isNextUnlocked) {
        // Draw soft drop shadow under the road
        final shadowPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..color = Colors.black.withValues(alpha: 0.04)
          ..strokeWidth = 16
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
        canvas.drawPath(path, shadowPaint);

        // Draw base border track
        basePaint.color = const Color(0xFFE5E5E5);
        basePaint.strokeWidth = 14;
        canvas.drawPath(path, basePaint);

        // Draw active white road
        roadPaint.strokeWidth = 8;
        canvas.drawPath(path, roadPaint);
      } else {
        // Locked path segment is dashed light gray
        basePaint.color = const Color(0xFFE5E5E5);
        basePaint.strokeWidth = 4;
        _drawDashedLine(canvas, path, basePaint);
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Path path, Paint paint) {
    const dashLength = 8.0;
    const gapLength = 6.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      bool draw = true;
      while (distance < metric.length) {
        final length = draw ? dashLength : gapLength;
        if (draw) {
          canvas.drawPath(
            metric.extractPath(distance, distance + length),
            paint,
          );
        }
        distance += length;
        draw = !draw;
      }
    }
  }

  @override
  bool shouldRepaint(_PathLinePainter oldDelegate) => false;
}
