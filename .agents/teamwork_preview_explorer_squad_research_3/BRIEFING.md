# BRIEFING — 2026-06-23T11:21:00Z

## Mission
Analyze security, caching, synchronization, offline-online state transitions, conflict resolution, memory leaks, and budget device compatibility for Pathfinder's direct fetching/caching architecture.

## 🔒 My Identity
- Archetype: QA and Risk Researcher
- Roles: QA and Risk Researcher
- Working directory: g:\Desktop\pathfinderApp\lib\data\services\
- Original parent: 3279088b-59df-4829-94f4-26b514a455b9
- Milestone: QA and Risk Research

## 🔒 Key Constraints
- Read-only investigation — do NOT implement.
- Must focus on architectural, security, state transition, cache synchronization, memory, and performance risks.
- Search for relevant literature or QA failure studies on arXiv.

## Current Parent
- Conversation ID: 3279088b-59df-4829-94f4-26b514a455b9
- Updated: 2026-06-23T11:21:00Z

## Investigation State
- **Explored paths**:
  - `lib/data/models/user_model.dart` (Hive adapter serialization gap)
  - `lib/data/models/squad_model.dart` (Data structures for squads and league summaries)
  - `lib/logic/auth/auth_provider.dart` (Auth synchronization logic and local database write overwrite bugs)
  - `lib/logic/squad_provider.dart` (Squad provider listening to Firestore streams without Hive integration)
  - `lib/data/services/device_tier_service.dart` (Device classification logic)
  - `lib/presentation/screens/splash/splash_screen.dart` (Unconditional heavy visual asset loads bypassing DeviceTierService)
  - `lib/screens/squad_screen.dart` (Provider-bypassing direct Hive save)
  - `lib/screens/ocean_race_screen.dart` (Layout/paint thrashing inside tight AnimatedBuilder loop)
  - `lib/screens/squad_details_screen.dart` (Redundant Firestore get read, lack of caching)
- **Key findings**:
  - **Hive Serialization Gap**: `UserModelAdapter` only serializes 13 of the 29 fields of `UserModel`. Critical user data (dob, characters, progress data like `subjectLevels`, city layout `cityBuildings`, character stage, invite codes) is lost upon loading from local cache, leading to local profile corruption.
  - **Direct Client Writes & Security Rule Vulnerability**: Writing complex logic (recaclulate league summaries, joining squads) directly on the client allows malicious users to falsify XP data or bypass restrictions.
  - **Stale-Read-Overwrite (Offline Sync Bug)**: Firestore listener automatically overwrites local cache upon reconnection, wiping out offline progress before offline writes are synchronized.
  - **Un-disposed Listeners**: Global registration of `SquadProvider` prevents its disposal, leaking streams and authorization errors post sign-out.
  - **Tight Loop Rebuilds**: `ocean_race_screen.dart` fetches Remote Config ships and calls `Image.network` inside a 60fps `AnimatedBuilder` loop, causing major frame rate drops on budget devices.
  - **Splash Screen Tier Ignored**: Device tier classes (`SplashLite`, `SplashMid`) exist but are unused; heavy animations are loaded unconditionally.
- **Unexplored areas**:
  - Detailed Cloud Functions codebase (if any) or actual Firestore Rules configuration file.

## Key Decisions Made
- Confirmed multiple high-priority bugs and architectural risks across local caching, offline sync, memory leaks, and performance on low-end devices.
- Structuring findings into a highly detailed handoff report in `handoff.md`.

## Artifact Index
- g:\Desktop\pathfinderApp\.agents\teamwork_preview_explorer_squad_research_3\handoff.md — Main analysis and research handoff.
