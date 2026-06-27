import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../logic/auth/auth_provider.dart';
import '../services/remote_config_service.dart';
import '../theme/app_theme.dart';
import 'package:intl/intl.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final remoteConfig = context.watch<RemoteConfigService>();

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ─── Header Section (Avatar & Basic Info) ───
            Container(
              width: double.infinity,
              padding: EdgeInsets.only(top: topPadding + 20, bottom: 30),
              decoration: const BoxDecoration(
                color: Colors.white,
              ),
              child: Column(
                children: [
                  // Back Button (Custom)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, color: Colors.black54),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Avatar
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          blurRadius: 15,
                          spreadRadius: 2,
                          offset: const Offset(0, 5),
                        )
                      ],
                    ),
                    child: ClipOval(
                      child: user.profile.isNotEmpty
                          ? Image.network(
                              user.profile,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _buildPlaceholder(),
                            )
                          : _buildPlaceholder(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Name
                  Text(
                    user.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF4B4B4B),
                      fontFamily: 'Hind Siliguri',
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Class Level
                  if (user.classLevel.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        'Class: ${user.classLevel}',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Divider
            Divider(color: Colors.grey.shade200, thickness: 2, height: 2),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Contact Info ───
                  const Text(
                    'Contact Info',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF4B4B4B),
                      fontFamily: 'Nunito',
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildContactCard(Icons.email_rounded, user.email, 'Email Address'),
                  const SizedBox(height: 12),
                  if (user.phone.isNotEmpty)
                    _buildContactCard(Icons.phone_rounded, user.phone, 'Phone Number'),

                  const SizedBox(height: 32),

                  // ─── Statistics ───
                  const Text(
                    'Statistics',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF4B4B4B),
                      fontFamily: 'Nunito',
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.5,
                    children: [
                      _buildStatCard(
                        title: 'Total XP',
                        value: NumberFormat.compact().format(user.totalXP),
                        iconData: Icons.bolt_rounded,
                        iconColor: const Color(0xFFFFC800),
                      ),
                      _buildStatCard(
                        title: 'Weekly XP',
                        value: NumberFormat.compact().format(user.weeklyXP),
                        iconData: Icons.bolt_rounded,
                        iconColor: const Color(0xFF58CC02),
                      ),
                      _buildStatCard(
                        title: 'Hearts',
                        value: user.hearts.toString(),
                        iconData: Icons.favorite_rounded,
                        iconColor: const Color(0xFFFF4B4B),
                      ),
                      _buildStatCard(
                        title: 'Balance',
                        value: NumberFormat.compact().format(user.balance),
                        iconColor: Colors.transparent, // Handled by imageUrl
                        imageUrl: remoteConfig.pekoCoinUrl,
                        fallbackIcon: Icons.monetization_on_rounded,
                        fallbackColor: const Color(0xFFFFD700),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // ─── Enrolled Subjects ───
                  const Text(
                    'Enrolled Subjects',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF4B4B4B),
                      fontFamily: 'Nunito',
                    ),
                  ),
                  const SizedBox(height: 16),
                  user.subjects.isNotEmpty
                      ? Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: user.subjects.map((subject) {
                            return _buildSubjectChip(subject);
                          }).toList(),
                        )
                      : const Text(
                          'No subjects enrolled yet.',
                          style: TextStyle(color: Colors.grey),
                        ),
                        
                  const SizedBox(height: 60), // Bottom padding
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.primaryLight,
      child: const Icon(Icons.person_rounded, size: 60, color: AppColors.primary),
    );
  }

  Widget _buildContactCard(IconData icon, String value, String subtitle) {
    if (value.isEmpty) value = 'Not provided';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFE5E5E5),
            offset: Offset(0, 4),
            blurRadius: 0,
          )
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFAFAFAF), size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4B4B4B),
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFAFAFAF),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    IconData? iconData,
    Color? iconColor,
    String? imageUrl,
    IconData? fallbackIcon,
    Color? fallbackColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
        // Duolingo 3D bottom border effect
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFE5E5E5),
            offset: Offset(0, 4),
            blurRadius: 0,
          )
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (imageUrl != null && imageUrl.isNotEmpty)
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Icon(fallbackIcon, color: fallbackColor, size: 24),
                  ),
                )
              else
                Icon(iconData, color: iconColor, size: 24),
              const SizedBox(width: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF4B4B4B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFFAFAFAF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectChip(String subjectName) {
    // Basic Bengali translation for subjects (same as Home Screen)
    final Map<String, String> subjectLabels = {
      'BanglaOne': 'বাংলা ১ম',
      'BAngla2nd': 'বাংলা ২য়',
      'EnglishOne': 'English 1st',
      'English2nd': 'English 2nd',
      'Math': 'গণিত',
      'HigherMath': 'উচ্চতর গণিত',
      'Science': 'বিজ্ঞান',
      'Biology': 'জীববিজ্ঞান',
      'Physics': 'পদার্থবিজ্ঞান',
      'Chemistry': 'রসায়ন',
      'ICT': 'ICT',
    };
    
    final displayLabel = subjectLabels[subjectName] ?? subjectName;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFE5E5E5),
            offset: Offset(0, 4),
            blurRadius: 0,
          )
        ],
      ),
      child: Text(
        displayLabel,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Color(0xFF4B4B4B),
          fontFamily: 'Hind Siliguri',
        ),
      ),
    );
  }
}
