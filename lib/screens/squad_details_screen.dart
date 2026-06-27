import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/remote_config_service.dart';
import '../theme/app_theme.dart';

class SquadDetailsScreen extends StatelessWidget {
  final String squadId;
  const SquadDetailsScreen({super.key, required this.squadId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      appBar: AppBar(
        title: const Text('স্কোয়াড ডিটেলস', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Hind Siliguri')),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('squads').doc(squadId).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('স্কোয়াড পাওয়া যায়নি (Not Found)', style: TextStyle(color: Colors.white, fontSize: 18)),
            );
          }

          final squadData = snapshot.data!.data() as Map<String, dynamic>;
          final totalXP = squadData['totalLifetimeXP'] ?? 0;
          final rc = Provider.of<RemoteConfigService>(context);
          final ship = rc.getShipForXP(totalXP);

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Squad Name
                Text(
                  squadData['squadName'] ?? 'অজানা স্কোয়াড',
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold, fontFamily: 'Hind Siliguri'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),
                
                // Ship Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 20, offset: const Offset(0, 10)),
                    ],
                  ),
                  child: Column(
                    children: [
                      if (ship.imageUrl.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: ship.imageUrl,
                          height: 140,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => const CircularProgressIndicator(),
                          errorWidget: (context, url, error) => const Icon(Icons.directions_boat, size: 100, color: Colors.white54),
                        )
                      else
                        const Icon(Icons.directions_boat, size: 100, color: Colors.white54),
                      const SizedBox(height: 20),
                      Text(
                        ship.name,
                        style: const TextStyle(color: Colors.amber, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Hind Siliguri'),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primary),
                        ),
                        child: Text(
                          'Rank: ${ship.rank}',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'মোট এক্সপি (Total XP): $totalXP',
                        style: const TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 40),

                // Members & Invite Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'স্কোয়াড মেম্বারস',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Hind Siliguri'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('ইনভাইট কোড কপি করা হয়েছে!')),
                        );
                      },
                      icon: const Icon(Icons.person_add, color: Colors.amber),
                      label: const Text('ইনভাইট করুন', style: TextStyle(color: Colors.amber, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Hind Siliguri')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                
                // Dummy Member List to show UI structure (Will be replaced with real data later)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 24,
                        backgroundImage: NetworkImage('https://cdn.jsdelivr.net/gh/Mahs-X/gameAssets@main/chare/Boy.png'),
                        backgroundColor: Colors.transparent,
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('আপনি (ক্যাপ্টেন)', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Hind Siliguri')),
                            Text('Active Now', style: TextStyle(color: Colors.greenAccent, fontSize: 12)),
                            Text('XP: 1200', style: TextStyle(color: Colors.amber, fontSize: 14)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.exit_to_app, color: Colors.redAccent),
                        onPressed: () {
                           ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('স্কোয়াড ছাড়ার অপশন!')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }
}
