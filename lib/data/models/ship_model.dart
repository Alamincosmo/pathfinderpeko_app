class ShipModel {
  final int tier;
  final String rank; // e.g., 'D', 'C', 'B', 'A', 'S'
  final int minXP;
  final String url;

  // Backward-compatible getters
  String get id => 'ship_$tier';
  String get name => 'Tier $tier';
  int get requiredXp => minXP;
  String get imageUrl => url;

  ShipModel({
    required this.tier,
    required this.rank,
    required this.minXP,
    required this.url,
  });

  factory ShipModel.fromMap(Map<String, dynamic> map) {
    return ShipModel(
      tier: map['tier'] ?? 1,
      rank: map['rank'] ?? 'D',
      minXP: map['minXP'] ?? 0,
      url: map['url'] ?? '',
    );
  }
}

