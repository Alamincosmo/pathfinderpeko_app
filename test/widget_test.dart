import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pathfinder/data/models/ship_model.dart';
import 'package:pathfinder/data/models/squad_model.dart';

void main() {
  group('ShipModel tests', () {
    test('should parse correctly from Map with new fields', () {
      final map = {
        'tier': 3,
        'rank': 'C',
        'minXP': 2300,
        'url': 'https://example.com/ship3.png',
      };
      
      final ship = ShipModel.fromMap(map);
      
      expect(ship.tier, 3);
      expect(ship.rank, 'C');
      expect(ship.minXP, 2300);
      expect(ship.url, 'https://example.com/ship3.png');
      
      // Backward-compatible getters
      expect(ship.id, 'ship_3');
      expect(ship.name, 'Tier 3');
      expect(ship.requiredXp, 2300);
      expect(ship.imageUrl, 'https://example.com/ship3.png');
    });

    test('should fall back to defaults when map fields are missing', () {
      final map = <String, dynamic>{};
      final ship = ShipModel.fromMap(map);

      expect(ship.tier, 1);
      expect(ship.rank, 'D');
      expect(ship.minXP, 0);
      expect(ship.url, '');

      // Backward-compatible getters
      expect(ship.id, 'ship_1');
      expect(ship.name, 'Tier 1');
      expect(ship.requiredXp, 0);
      expect(ship.imageUrl, '');
    });
  });

  group('RemoteConfig JSON Parsing structure tests', () {
    test('should parse root map and ships list correctly, and sort by requiredXp', () {
      const jsonStr = '''
      {
        "ships": [
          { "tier": 2, "rank": "D", "minXP": 800, "url": "url2" },
          { "tier": 1, "rank": "D", "minXP": 0, "url": "url1" },
          { "tier": 3, "rank": "C", "minXP": 2300, "url": "url3" }
        ]
      }
      ''';

      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final rawList = decoded['ships'] as List<dynamic>;
      final ships = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();

      expect(ships.length, 3);

      // Before sorting
      expect(ships[0].tier, 2);
      expect(ships[1].tier, 1);
      expect(ships[2].tier, 3);

      // Sort
      ships.sort((a, b) => a.requiredXp.compareTo(b.requiredXp));

      // After sorting
      expect(ships[0].tier, 1);
      expect(ships[1].tier, 2);
      expect(ships[2].tier, 3);
      expect(ships[0].requiredXp, 0);
      expect(ships[1].requiredXp, 800);
      expect(ships[2].requiredXp, 2300);
    });
  });

  group('LeagueModel and LeagueSquadEntry tests', () {
    test('LeagueSquadEntry should parse from map correctly', () {
      final map = {
        'squadId': 'squad_abc',
        'squadName': 'দুরন্ত বাজপাখি',
        'emblemId': 3,
        'weeklyXP': 450,
        'totalLifetimeXP': 12000,
        'memberStages': [2, 1, 3],
        'memberProfiles': ['url1', 'url2', 'url3'],
        'shipUrl': 'https://example.com/rowboat.png',
      };

      final entry = LeagueSquadEntry.fromMap(map);

      expect(entry.squadId, 'squad_abc');
      expect(entry.squadName, 'দুরন্ত বাজপাখি');
      expect(entry.emblemId, 3);
      expect(entry.weeklyXP, 450);
      expect(entry.totalLifetimeXP, 12000);
      expect(entry.memberStages, [2, 1, 3]);
      expect(entry.memberProfiles, ['url1', 'url2', 'url3']);
      expect(entry.shipUrl, 'https://example.com/rowboat.png');
    });

    test('LeagueModel should parse squads map and contain all metadata', () {
      final map = {
        'weekNumber': 2,
        'seasonNumber': 1,
        'startAt': Timestamp.now(),
        'endAt': Timestamp.now(),
        'status': 'active',
        'isDevLeague': false,
        'createdAt': Timestamp.now(),
        'updatedAt': Timestamp.now(),
        'squadIds': ['squad_1', 'squad_2'],
        'squads': {
          'squad_1': {
            'squadId': 'squad_1',
            'squadName': 'Squad One',
            'emblemId': 1,
            'weeklyXP': 100,
            'totalLifetimeXP': 2000,
            'memberStages': [1, 2],
            'memberProfiles': [],
            'shipUrl': 'ship_url_1',
          },
          'squad_2': {
            'squadId': 'squad_2',
            'squadName': 'Squad Two',
            'emblemId': 2,
            'weeklyXP': 200,
            'totalLifetimeXP': 4000,
            'memberStages': [2, 2],
            'memberProfiles': [],
            'shipUrl': 'ship_url_2',
          }
        }
      };

      final league = LeagueModel.fromMap(map, 'league_xyz');

      expect(league.leagueId, 'league_xyz');
      expect(league.weekNumber, 2);
      expect(league.status, 'active');
      expect(league.squadIds, ['squad_1', 'squad_2']);
      expect(league.squads.length, 2);
      expect(league.squads['squad_1']?.squadName, 'Squad One');
      expect(league.squads['squad_2']?.weeklyXP, 200);

      // Verify sorted order in memory sorting logic
      final sortedList = league.squads.values.toList();
      sortedList.sort((a, b) => b.weeklyXP.compareTo(a.weeklyXP));
      
      expect(sortedList[0].squadId, 'squad_2');
      expect(sortedList[1].squadId, 'squad_1');
    });

    test('LeagueModel squads with equal weeklyXP should sort deterministically by squadId', () {
      final squads = {
        'squad_b': const LeagueSquadEntry(
          squadId: 'squad_b',
          squadName: 'Squad B',
          emblemId: 1,
          weeklyXP: 100,
          totalLifetimeXP: 1000,
          memberStages: [],
          memberProfiles: [],
          shipUrl: '',
        ),
        'squad_a': const LeagueSquadEntry(
          squadId: 'squad_a',
          squadName: 'Squad A',
          emblemId: 1,
          weeklyXP: 100,
          totalLifetimeXP: 1000,
          memberStages: [],
          memberProfiles: [],
          shipUrl: '',
        ),
        'squad_c': const LeagueSquadEntry(
          squadId: 'squad_c',
          squadName: 'Squad C',
          emblemId: 1,
          weeklyXP: 150,
          totalLifetimeXP: 1000,
          memberStages: [],
          memberProfiles: [],
          shipUrl: '',
        ),
      };

      final sortedList = squads.values.toList();
      sortedList.sort((a, b) {
        final cmp = b.weeklyXP.compareTo(a.weeklyXP);
        if (cmp != 0) return cmp;
        return a.squadId.compareTo(b.squadId);
      });

      // WeeklyXP descending first, then squadId ascending
      expect(sortedList[0].squadId, 'squad_c'); // weeklyXP = 150
      expect(sortedList[1].squadId, 'squad_a'); // weeklyXP = 100, squadId = 'squad_a' (alphabetic tie-breaker)
      expect(sortedList[2].squadId, 'squad_b'); // weeklyXP = 100, squadId = 'squad_b'
    });
  });
}
