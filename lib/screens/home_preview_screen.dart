import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../theme/app_theme.dart';
import '../../logic/auth/auth_provider.dart';
import '../../data/models/user_model.dart';
import '../../services/remote_config_service.dart';
import '../../widgets/map_building.dart';
import 'subject_level_screen.dart';
import 'welcome_screen.dart';
import 'profile_screen.dart';
import 'squad_screen.dart';
import '../../services/asset_sync_service.dart';
import '../../widgets/download_subject_dialog.dart';

class HomePreviewScreen extends StatefulWidget {
  const HomePreviewScreen({super.key});

  @override
  State<HomePreviewScreen> createState() => _HomePreviewScreenState();
}

class _HomePreviewScreenState extends State<HomePreviewScreen> {
  int _currentNavIndex = 0;
  final TransformationController _transformController = TransformationController();
  
  // Dragging State
  String? _editingBuildingId;
  double? _tempDragX;
  double? _tempDragY;
  bool _isValidPosition = true;
  final Set<String> _collidingBuildings = {};

  @override
  void initState() {
    super.initState();
    // Make the status bar transparent so the map feels immersive
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    
    // --- Auto Inject Default Building ---
    // If the user has 0 buildings, give them buildings based on their subjects.
    final authProviderRead = context.read<AuthProvider>();
    if (user.cityBuildings.isEmpty && user.subjects.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Scattered coordinates for up to 12 buildings so they don't overlap
        final scatteredCoords = [
          const Offset(0.50, 0.45), const Offset(0.35, 0.55), const Offset(0.65, 0.60),
          const Offset(0.40, 0.70), const Offset(0.70, 0.40), const Offset(0.25, 0.45),
          const Offset(0.55, 0.80), const Offset(0.20, 0.65), const Offset(0.80, 0.50),
          const Offset(0.45, 0.30), const Offset(0.30, 0.35), const Offset(0.75, 0.70),
        ];

        final defaultBuildings = user.subjects.asMap().entries.map((entry) {
          final index = entry.key;
          final subject = entry.value;
          final coords = scatteredCoords[index % scatteredCoords.length];
          return BuildingModel(
            id: subject,
            name: subject,
            spriteAsset: 'assets/images/Spritesheet.webp',
            xPercent: coords.dx,
            yPercent: coords.dy,
          );
        }).toList();
        authProviderRead.updateCityBuildings(defaultBuildings);
      });
    }

    // Removing unused subjectLabels

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ─── Layer 1: Interactive Map ──────────────────
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Screen dimensions
                final screenW = constraints.maxWidth;
                final screenH = constraints.maxHeight;

                // Original image aspect ratio (portrait map)
                // We set image width = screen width, then calculate
                // the proportional height. If the image is taller than
                // the screen, the user can pan vertically.
                // If shorter, we stretch width to fill height instead.
                const double imgAspect = 1024 / 1820; // width/height of myBAckground.png (approx)
                
                double mapW = screenW;
                double mapH = mapW / imgAspect;

                // If the calculated height is shorter than screen, scale up
                if (mapH < screenH) {
                  mapH = screenH;
                  mapW = mapH * imgAspect;
                }

                return InteractiveViewer(
                  transformationController: _transformController,
                  minScale: 1.0,
                  maxScale: 3.5,
                  // Disable map panning if we are currently dragging a building
                  panEnabled: _editingBuildingId == null,
                  scaleEnabled: _editingBuildingId == null,
                  boundaryMargin: EdgeInsets.zero,
                  child: SizedBox(
                    width: mapW,
                    height: mapH,
                    child: Stack(
                      children: [
                        // Background Map Image
                        Image.asset(
                          'assets/images/myBAckground.png',
                          fit: BoxFit.fill,
                          width: mapW,
                          height: mapH,
                        ),

                        // Edit Mode Grid Overlay
                        if (_editingBuildingId != null)
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _GridOverlayPainter(),
                            ),
                          ),

                        // ─── Dynamic Buildings ───
                        ...user.cityBuildings.map((building) {
                          final isEditing = _editingBuildingId == building.id;
                          
                          // Use temporary drag coordinates if editing, else use saved coordinates
                          final currentX = isEditing && _tempDragX != null ? _tempDragX! : building.xPercent;
                          final currentY = isEditing && _tempDragY != null ? _tempDragY! : building.yPercent;

                          // The sprite's pixel size on the map
                          final spriteSize = mapW * building.sizePercent;

                          // Center the sprite at the percentage coordinate.
                          // The MapBuilding widget's main visual is the sprite, which is
                          // inside a Column (label + bar + sprite + buttons).
                          // We want the SPRITE CENTER to be at (currentX, currentY).
                          // The Positioned uses top-left corner, so we offset by half sprite size.
                          // We use Alignment + FractionalTranslation to anchor the center.
                          final leftPx = mapW * currentX - spriteSize / 2;
                          final topPx = mapH * currentY - spriteSize / 2;

                          // Dynamic Metadata from Remote Config
                          final remoteConfig = context.watch<RemoteConfigService>();
                          // Roughly estimate building level from total completed levels (for now)
                          final level = (user.completedLevels.length / 5).floor() + 1;
                          final subjectMeta = remoteConfig.getSubject(building.id);
                          String spriteUrl = remoteConfig.getBuildingSpriteUrl(building.id, level);
                          
                          // Offline First: Check local cache for sprite
                          if (subjectMeta != null) {
                            final localPath = AssetSyncService.instance.getLocalSpritePathSync(subjectMeta);
                            if (localPath != null) {
                              spriteUrl = localPath;
                            }
                          }

                          final displayName = subjectMeta?.displayName ?? building.name;
                          final subjectColor = subjectMeta?.color ?? const Color(0xFF58CC02);

                          return Positioned(
                            left: leftPx,
                            top: topPx,
                            child: MapBuilding(
                              name: displayName,
                              spriteAsset: spriteUrl,
                              columns: building.columns,
                              rows: building.rows,
                              totalFrames: building.totalFrames,
                              progressFilled: building.progressFilled,
                              progressTotal: building.progressTotal,
                              size: spriteSize,
                              isEditing: isEditing,
                              isMapInEditMode: _editingBuildingId != null,
                              isValidPosition: _isValidPosition,
                              isColliding: _collidingBuildings.contains(building.id),
                              onTap: isEditing ? null : () async {
                                if (subjectMeta == null) return;
                                
                                final isUpToDate = await AssetSyncService.instance.isDataUpToDate(subjectMeta);
                                
                                void navigateToSubject() {
                                  if (!mounted) return;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => SubjectLevelScreen(
                                        subjectId: building.id,
                                        subjectDisplayName: displayName,
                                        subjectColor: subjectColor,
                                      ),
                                    ),
                                  );
                                }

                                if (!isUpToDate && context.mounted) {
                                  final success = await showDialog<bool>(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (ctx) => DownloadSubjectDialog(subject: subjectMeta),
                                  );
                                  if (success == true) {
                                    navigateToSubject();
                                  }
                                } else {
                                  navigateToSubject();
                                }
                              },
                              
                              // Double tap or Long Press enters edit mode
                              onDoubleTap: () {
                                if (_editingBuildingId == null) {
                                  setState(() {
                                    _editingBuildingId = building.id;
                                    _tempDragX = building.xPercent;
                                    _tempDragY = building.yPercent;
                                    _isValidPosition = true;
                                    _collidingBuildings.clear();
                                  });
                                }
                              },
                              onLongPress: () {
                                if (_editingBuildingId == null) {
                                  setState(() {
                                    _editingBuildingId = building.id;
                                    _tempDragX = building.xPercent;
                                    _tempDragY = building.yPercent;
                                    _isValidPosition = true;
                                    _collidingBuildings.clear();
                                  });
                                }
                              },
                              
                              // ═══ REAL-TIME OBSTACLE BLOCKING ═══
                              // The building CANNOT clip through others.
                              // We check the proposed position BEFORE accepting it.
                              onDragUpdate: (details) {
                                if (isEditing) {
                                  setState(() {
                                    // Proposed new position
                                    final dxPercent = details.delta.dx / mapW;
                                    final dyPercent = details.delta.dy / mapH;
                                    
                                    final proposedX = (_tempDragX! + dxPercent).clamp(0.05, 0.95);
                                    final proposedY = (_tempDragY! + dyPercent).clamp(0.05, 0.95);

                                    // ─── Collision Check ───
                                    // The footprint radius in percentage space.
                                    // sprite occupies building.sizePercent of mapW.
                                    // For X: radius = sizePercent / 2
                                    // For Y: radius = (sizePercent * mapW) / (2 * mapH)
                                    //   because Y percentages map to mapH, not mapW.
                                    final double myRadiusX = building.sizePercent * 0.55; // half sprite + tiny buffer
                                    final double myRadiusY = myRadiusX * (mapW / mapH); // aspect-corrected

                                    bool canMoveX = true;
                                    bool canMoveY = true;
                                    _collidingBuildings.clear();

                                    for (var other in user.cityBuildings) {
                                      if (other.id == building.id) continue;

                                      final double otherRadiusX = other.sizePercent * 0.55;
                                      final double otherRadiusY = otherRadiusX * (mapW / mapH);

                                      // Min allowed distance between centers (sum of radii)
                                      final double minDistX = myRadiusX + otherRadiusX;
                                      final double minDistY = myRadiusY + otherRadiusY;

                                      // Check full proposed move (both X and Y)
                                      final dxFull = (proposedX - other.xPercent).abs();
                                      final dyFull = (proposedY - other.yPercent).abs();

                                      if (dxFull < minDistX && dyFull < minDistY) {
                                        // Full move collides. Check which axis is blocked.
                                        _collidingBuildings.add(other.id);
                                        _collidingBuildings.add(building.id);

                                        // Check X-only move (keep old Y)
                                        final dxOnly = (proposedX - other.xPercent).abs();
                                        final dyOld = (_tempDragY! - other.yPercent).abs();
                                        if (dxOnly < minDistX && dyOld < minDistY) {
                                          canMoveX = false;
                                        }

                                        // Check Y-only move (keep old X)
                                        final dxOld = (_tempDragX! - other.xPercent).abs();
                                        final dyOnly = (proposedY - other.yPercent).abs();
                                        if (dxOld < minDistX && dyOnly < minDistY) {
                                          canMoveY = false;
                                        }
                                      }
                                    }

                                    // Wall-sliding: allow movement on non-blocked axes
                                    if (canMoveX) _tempDragX = proposedX;
                                    if (canMoveY) _tempDragY = proposedY;

                                    _isValidPosition = canMoveX || canMoveY || _collidingBuildings.isEmpty;

                                    // Re-check final position for coloring
                                    if (_collidingBuildings.isEmpty) {
                                      _isValidPosition = true;
                                    } else {
                                      // If we successfully slid away, clear collision
                                      _collidingBuildings.clear();
                                      for (var other in user.cityBuildings) {
                                        if (other.id == building.id) continue;
                                        final double otherRadiusX = other.sizePercent * 0.55;
                                        final double otherRadiusY = otherRadiusX * (mapW / mapH);
                                        final double minDistX = myRadiusX + otherRadiusX;
                                        final double minDistY = myRadiusY + otherRadiusY;
                                        final dxFinal = (_tempDragX! - other.xPercent).abs();
                                        final dyFinal = (_tempDragY! - other.yPercent).abs();
                                        if (dxFinal < minDistX && dyFinal < minDistY) {
                                          _collidingBuildings.add(other.id);
                                          _collidingBuildings.add(building.id);
                                          _isValidPosition = false;
                                        }
                                      }
                                    }
                                  });
                                }
                              },
                              
                              // Save the new position
                              onSave: () async {
                                if (_tempDragX != null && _tempDragY != null) {
                                  building.xPercent = _tempDragX!;
                                  building.yPercent = _tempDragY!;
                                  
                                  // Call provider to save to Firebase
                                  await context.read<AuthProvider>().updateCityBuildings(user.cityBuildings);
                                }
                                setState(() {
                                  _editingBuildingId = null;
                                  _tempDragX = null;
                                  _tempDragY = null;
                                  _collidingBuildings.clear();
                                });
                              },
                              
                              // Cancel edits
                              onCancel: () {
                                setState(() {
                                  _editingBuildingId = null;
                                  _tempDragX = null;
                                  _tempDragY = null;
                                  _collidingBuildings.clear();
                                });
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // ─── Layer 2: Top HUD ─────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopHUD(
              hearts: user.hearts,
              weeklyXP: user.weeklyXP,
              balance: user.balance,
              profileUrl: user.profile,
              onProfileTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
              onSettingsTap: () async {
                final nav = Navigator.of(context);
                await authProvider.signOut();
                nav.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                  (route) => false,
                );
              },
            ),
          ),

          // ─── Layer 3: Bottom Navigation Dock ──────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _BottomDock(
              currentIndex: _currentNavIndex,
              onTap: (index) {
                setState(() => _currentNavIndex = index);
                if (index == 1) {
                  // Squad tab — push as full screen
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SquadScreen()),
                  );
                  // Reset index back so home stays selected
                  Future.delayed(const Duration(milliseconds: 100), () {
                    if (mounted) setState(() => _currentNavIndex = 0);
                  });
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// Top HUD (Heads-Up Display)
// ═══════════════════════════════════════════════════

class _TopHUD extends StatelessWidget {
  final int hearts;
  final int weeklyXP;
  final int balance;
  final String profileUrl;
  final VoidCallback onProfileTap;
  final VoidCallback onSettingsTap;

  const _TopHUD({
    required this.hearts,
    required this.weeklyXP,
    required this.balance,
    required this.profileUrl,
    required this.onProfileTap,
    required this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + 8,
        left: 12,
        right: 12,
        bottom: 10,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.7),
            Colors.black.withValues(alpha: 0.3),
            Colors.transparent,
          ],
          stops: const [0.0, 0.7, 1.0],
        ),
      ),
      child: Row(
        children: [
          // Profile Avatar
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: ClipOval(
                child: profileUrl.isNotEmpty
                    ? Image.network(profileUrl, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          child: const Icon(Icons.person, color: Colors.white, size: 22),
                        ),
                      )
                    : Container(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        child: const Icon(Icons.person, color: Colors.white, size: 22),
                      ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Hearts Pill
          _HudPill(
            icon: Icons.favorite,
            iconColor: const Color(0xFFFF4B4B),
            value: hearts.toString(),
          ),

          const SizedBox(width: 8),

          // XP Pill (Weekly XP with PekoCoin)
          _HudPill(
            icon: Icons.bolt,
            iconColor: const Color(0xFF58CC02),
            textColor: const Color(0xFF58CC02),
            value: _formatNumber(weeklyXP),
            imageUrl: context.read<RemoteConfigService>().pekoCoinUrl,
          ),

          const Spacer(),

          // Balance Pill (Coin)
          _HudPill(
            icon: Icons.monetization_on,
            iconColor: const Color(0xFFFFD700),
            value: _formatNumber(balance),
            isHighlighted: true,
          ),

          const SizedBox(width: 8),

          // Settings
          GestureDetector(
            onTap: onSettingsTap,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.settings_rounded, color: Colors.white70, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int num) {
    if (num >= 1000000) return '${(num / 1000000).toStringAsFixed(1)}M';
    if (num >= 1000) return '${(num / 1000).toStringAsFixed(1)}K';
    return num.toString();
  }
}

// ═══════════════════════════════════════════════════
// HUD Pill Widget (Individual Stat Chip)
// ═══════════════════════════════════════════════════

class _HudPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final bool isHighlighted;
  final String? imageUrl;
  final Color? textColor;

  const _HudPill({
    required this.icon,
    required this.iconColor,
    required this.value,
    this.isHighlighted = false,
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
            : (isHighlighted
                ? Colors.amber.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.12)),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isCoin 
              ? const Color(0xFFFFD700) 
              : (isHighlighted
                  ? Colors.amber.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.15)),
          width: isCoin ? 1.5 : 1,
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
            Icon(icon, color: iconColor, size: 18),
          SizedBox(width: isCoin ? 6 : 5),
          Text(
            value,
            style: TextStyle(
              color: isCoin ? const Color(0xFFB8860B) : (textColor ?? Colors.white), // Dark GoldenRod if coin
              fontSize: isCoin ? 15 : 14,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// Bottom Navigation Dock (Gamified)
// ═══════════════════════════════════════════════════

class _BottomDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomDock({
    required this.currentIndex,
    required this.onTap,
  });

  static const List<_DockItem> _items = [
    _DockItem(icon: Icons.home_rounded, label: 'Home'),
    _DockItem(icon: Icons.directions_boat_rounded, label: 'Squad'),
    _DockItem(icon: Icons.leaderboard_rounded, label: 'Rank'),
    _DockItem(icon: Icons.store_rounded, label: 'Store'),
    _DockItem(icon: Icons.menu_book_rounded, label: 'eBook'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      margin: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: bottomPadding + 12,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(_items.length, (index) {
          final isSelected = index == currentIndex;
          return GestureDetector(
            onTap: () => onTap(index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _items[index].icon,
                    color: isSelected ? AppColors.primary : Colors.white38,
                    size: isSelected ? 28 : 24,
                  ),
                  if (isSelected) ...[
                    const SizedBox(height: 2),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DockItem {
  final IconData icon;
  final String label;
  const _DockItem({required this.icon, required this.label});
}

// ─────────────────────────────────────────────
// Grid Overlay Painter
// ─────────────────────────────────────────────
class _GridOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    
    // Isometric Transform: Translate to center, scale Y by 0.5, rotate 45 deg, translate back
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(1.0, 0.5);
    canvas.rotate(0.785398); // 45 degrees in radians
    canvas.translate(-size.width / 2, -size.height / 2);

    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 1.0;
    
    // Draw a larger grid to cover the canvas after rotation
    const double gridSize = 50.0;
    final double extend = size.width * 0.5; // Draw beyond bounds so corners aren't empty
    
    // Vertical lines
    for (double x = -extend; x <= size.width + extend; x += gridSize) {
      canvas.drawLine(Offset(x, -extend), Offset(x, size.height + extend), paint);
    }
    // Horizontal lines
    for (double y = -extend; y <= size.height + extend; y += gridSize) {
      canvas.drawLine(Offset(-extend, y), Offset(size.width + extend, y), paint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
