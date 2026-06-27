# BRIEFING — 2026-06-23T18:30:00+06:00

## Mission
Analyze ShipModel, RemoteConfigService, and OceanRaceScreen to recommend changes for parsing a new JSON structure for ships and retrieve ship data based on XP.

## 🔒 My Identity
- Archetype: Explorer 1
- Roles: Teamwork explorer, read-only investigator
- Working directory: g:\Desktop\pathfinderApp\.agents\teamwork_preview_explorer_m1_1
- Original parent: ae3c4a9d-e656-4f90-8a1c-2e5367e58a63
- Milestone: Milestone 1

## 🔒 Key Constraints
- Read-only investigation — do NOT implement.
- Code-only network mode (no external APIs or network calls).

## Current Parent
- Conversation ID: ae3c4a9d-e656-4f90-8a1c-2e5367e58a63
- Updated: not yet

## Investigation State
- **Explored paths**:
  - `lib/data/models/ship_model.dart`
  - `lib/services/remote_config_service.dart`
  - `lib/screens/ocean_race_screen.dart`
  - `lib/screens/squad_details_screen.dart`
- **Key findings**:
  - `ShipModel` is parsed in `RemoteConfigService` from the remote config key `"squad_ships"`.
  - The new JSON structure is a JSON Object with a `"ships"` key containing a list of objects, whereas the legacy format was a direct JSON List.
  - The new JSON fields map to existing fields as: `tier` -> `id` (or new field), `rank` -> `rank`, `minXP` -> `requiredXp`, `url` -> `imageUrl`.
  - `ocean_race_screen.dart` and `squad_details_screen.dart` access `imageUrl`, `rank`, and `name`.
  - Adding backward compatibility getters in `ShipModel` allows changing the JSON format without changing any UI screens.
- **Unexplored areas**: None.

## Key Decisions Made
- Selected two distinct paths of implementation to recommend: Option A (fully backward-compatible via getters) and Option B (full refactor of model and dependent screens).

## Artifact Index
- g:\Desktop\pathfinderApp\.agents\teamwork_preview_explorer_m1_1\ORIGINAL_REQUEST.md — Original request details.
