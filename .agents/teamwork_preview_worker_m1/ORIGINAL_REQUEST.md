## 2026-06-23T18:24:26Z
You are the Worker.
Your working directory is: g:\Desktop\pathfinderApp\.agents\teamwork_preview_worker_m1

Your task is to implement the modifications for Milestone 1: Ship Config Parsing.
Use the Explorer findings from Explorer 3 (in g:\Desktop\pathfinderApp\.agents\teamwork_preview_explorer_m1_3\analysis.md).
Specifically, implement Option 1 (the Backward-Compatible Adapter Approach):
1. Update `lib/data/models/ship_model.dart` to use the new properties (`tier`, `rank`, `minXP`, `url`) while exposing the backward-compatible adapter getters (`id`, `name`, `requiredXp`, `imageUrl`).
2. Update `lib/services/remote_config_service.dart` fallback JSON configuration `_kDefaultSquadShips` and the JSON parsing block in `_parseCatalog()` to parse the new structure correctly (using the root map and the list under `ships` key, then sorting by `requiredXp`).
3. Run `flutter test` to ensure there are no regressions.
4. Write your handoff.md in your working directory summarizing what was changed and the test/build verification results.

MANDATORY INTEGRITY WARNING:
> DO NOT CHEAT. All implementations must be genuine. DO NOT
> hardcode test results, create dummy/facade implementations, or
> circumvent the intended task. A Forensic Auditor will independently
> verify your work. Integrity violations WILL be detected and your
> work WILL be rejected.
