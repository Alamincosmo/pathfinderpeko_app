# Project: Boom Beach-style Isometric Ocean Race UI in Flutter

## Architecture
The Squad League Ocean Race view consists of:
1. **Data Layer (`lib/data/models/ship_model.dart`, `lib/services/remote_config_service.dart`)**:
   - `ShipModel`: Models the ship with properties `tier`, `rank`, `minXp`, and `url`.
   - `RemoteConfigService`: Fetches, default-binds, and parses the ship configuration and dynamic league islands configuration.
2. **Visual Engine / Presentation Layer (`lib/screens/widgets/`)**:
   - `IsometricOceanPainter`: Renders an infinitely tiling isometric ocean surface using optimized canvas matrix transformations or tiled isometric textures/polygons with animated wave vertices.
   - `ZoneBuoyPainter`: Renders 10 floating visual markers (buoys/flags) on the coordinate space.
   - `LeagueIslandWidget`: Dynamic visual element representing the destination island on the far right, matching the squad's league.
   - `OceanRaceScreen`: Orchestrates the parallax background layers, the ocean painter, the floating markers, the dynamic island, the animated ships, and user controls.

## Milestones
| # | Name | Scope | Dependencies | Status |
|---|------|-------|-------------|--------|
| M1| Ship Config Parsing | Update ShipModel and RemoteConfigService to parse the new ship JSON schema and fallback defaults | none | PLANNED |
| M2| Performant Isometric Ocean | Implement infinitely tiling, optimized isometric ocean CustomPainter with wave vertex animations | M1 | PLANNED |
| M3| 10-Zone Markers & Islands | Draw 10 floating buoys/markers and render dynamic League Island on the far right using Remote Config URLs | M2 | PLANNED |
| M4| Ship Placement & Bobbing | Place ships correctly on the isometric coordinate grid based on their zone, with realistic bobbing/pitching effects | M3 | PLANNED |
| M5| End-to-End Verification | Verify 60fps performance, error/fallback states, code quality, and run the Forensic Auditor | M4 | PLANNED |

## Interface Contracts
### `ShipModel`
- Properties:
  - `final int tier`
  - `final String rank`
  - `final int minXp`
  - `final String url`
- Factory:
  - `factory ShipModel.fromMap(Map<String, dynamic> map)`
  - Parses `tier`, `rank`, `minXP` (as `minXp`), and `url`.

### `RemoteConfigService`
- Configuration Keys:
  - `"squad_ships"`: `{ "ships": [ { "tier": 1, "rank": "D", "minXP": 0, "url": "..." } ] }`
  - `"league_islands"`: `{ "bronze_league": "https://...", "silver_league": "https://..." }` (default mappings for Bronze/Silver/Gold/etc.)
- Methods:
  - `ShipModel getShipForXP(int xp)`: Scans sorted ships list and returns the best matching ship for given lifetime XP.
  - `String getLeagueIslandUrl(String leagueId)`: Resolves dynamic island image URL based on leagueId.

### Isometric Coordinates Projection
- Standard 2.5D projection mapping from virtual 2D space `(x, y)` to screen coordinates `(screenX, screenY)`:
  - `screenX = centerOfScreen.x + (x - y) * cos(30)`
  - `screenY = centerOfScreen.y + (x + y) * sin(30)`
- Visually, the race is a horizontal journey from left (Zone 10 / start) to right (Zone 1 / destination island).
