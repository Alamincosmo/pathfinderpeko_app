## 2026-06-24T02:09:15Z
You are the Model Architecture Explorer (teamwork_preview_explorer). Your working directory is g:\Desktop\pathfinderApp\.agents\teamwork_preview_explorer_m1_1_run2\.
Please perform a read-only exploration of the Pathfinder codebase.
Objective: Propose the detailed design and implementation strategy for:
1. NoSQL Micro-League data models (R1): Create/refactor LeagueModel and LeagueSquadEntry in lib/data/models/ and lib/data/models/squad_model.dart if applicable.
2. Matchmaking transactions (R2): Propose where and how to query leagues with limit(1) and add a squad in an atomic transaction in lib/services/squad_service.dart.
3. Client-side ranking/sorting (R3): How to sort squads by weeklyXP descending in SquadProvider and render them on OceanRaceScreen without saving zones/ranks in Firestore.
4. Dynamic ship upgrades (R4): How to update squad ship URL dynamically when totalLifetimeXP changes, using Remote Config.
Write a comprehensive report to g:\Desktop\pathfinderApp\.agents\teamwork_preview_explorer_m1_1_run2\analysis.md outlining class models, method signatures, file changes, and potential risks. Report back when finished.
