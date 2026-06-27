# BRIEFING — 2026-06-23T12:20:30Z

## Mission
Implement performant Boom Beach-style top-down isometric 2D ocean race UI in Flutter.

## 🔒 My Identity
- Archetype: teamwork_preview_orchestrator
- Roles: orchestrator, user_liaison, human_reporter, successor
- Working directory: g:\Desktop\pathfinderApp\.agents\teamwork_preview_orchestrator_ocean_race
- Original parent: sentinel (main agent)
- Original parent conversation ID: c9981bf1-6c93-404c-9c14-5a482bafb397

## 🔒 My Workflow
- **Pattern**: Project
- **Scope document**: g:\Desktop\pathfinderApp\.agents\teamwork_preview_orchestrator_ocean_race\PROJECT.md
1. **Decompose**: Split implementation into logical milestones (ocean rendering, ship parsing/placement, 10-zone visual markers, dynamic league islands, E2E/integration testing).
2. **Dispatch & Execute** (pick ONE):
   - **Delegate (sub-orchestrator)**: When an item is too large, spawn a sub-orchestrator for it.
3. **On failure** (in this order):
   - Retry: nudge stuck agent or re-send task
   - Replace: spawn fresh agent with partial progress
   - Skip: proceed without (only if non-critical)
   - Redistribute: split stuck agent's remaining work
   - Redesign: re-partition decomposition
   - Escalate: report to parent (sub-orchestrators only, last resort)
4. **Succession**: self-succeed at 16 spawns, write handoff.md, spawn successor.
- **Work items**:
  1. Decompose requirements & layout architecture [done]
  2. Setup E2E Testing Track [pending]
  3. Milestone 1: Ship Config Parsing [pending]
  4. Milestone 2: Performant Isometric Ocean CustomPainter [pending]
  5. Milestone 3: 10-Zone Markers & Dynamic Island [pending]
  6. Milestone 4: Ship Placement & Bobbing [pending]
  7. Milestone 5: End-to-End Verification & Audit [pending]
- **Current phase**: 1
- **Current focus**: Milestone 1: Ship Config Parsing

## 🔒 Key Constraints
- Performant isometric ocean rendering (no massive images, use tiling or GLSL shaders).
- Parse Remote Config ship JSON structure correctly and visually render dynamically.
- Implement 10-zone system using floating isometric markers.
- Fetch dynamic league island from Remote Config for Zone 10.
- All implementations must pass the Forensic Auditor's validation checks.

## Current Parent
- Conversation ID: c9981bf1-6c93-404c-9c14-5a482bafb397
- Updated: not yet

## Key Decisions Made
- Chose Canvas-based isometric matrix scaling + translation and custom rendering approach for 60fps performance on low-end devices.

## Team Roster
| Agent | Type | Work Item | Status | Conv ID |
|-------|------|-----------|--------|---------|
| Explorer 1 | teamwork_preview_explorer | Milestone 1 Investigation | completed | 632f67a3-fcb1-4203-9287-1da0dc1f5d0f |
| Explorer 2 | teamwork_preview_explorer | Milestone 1 Investigation | completed | 9901700f-d6d0-4f8c-af40-ee80957452d6 |
| Explorer 3 | teamwork_preview_explorer | Milestone 1 Investigation | completed | 01a54c97-81eb-4aa2-a48f-25cf7f3d9d64 |
| Worker 1 | teamwork_preview_worker | Milestone 1 Implementation | completed | 8d77439a-0970-4816-9bc2-c5b79131b2d1 |
| Explorer 1 (M2) | teamwork_preview_explorer | Milestone 2 Investigation | completed | 2443f044-bd6f-4218-bac5-68ae10bb1402 |
| Explorer 2 (M2) | teamwork_preview_explorer | Milestone 2 Investigation | completed | 932217f8-9562-4e18-ab0d-e9b5e0b6f0ee |
| Explorer 3 (M2) | teamwork_preview_explorer | Milestone 2 Investigation | completed | e1913b0a-6f44-49d6-929a-a5fa8de7f0ee |
| Worker 2 | teamwork_preview_worker | Milestone 2 Implementation | in-progress | a2c56a3a-14a6-4a1a-8370-a8de27ce8d8d |

## Succession Status
- Succession required: no
- Spawn count: 8 / 16
- Pending subagents: a2c56a3a-14a6-4a1a-8370-a8de27ce8d8d
- Predecessor: none
- Successor: not yet spawned

## Active Timers
- Heartbeat cron: task-19
- Safety timer: none
- On succession: kill all timers before spawning successor
- On context truncation: run `manage_task(Action="list")` — re-create if missing

## Artifact Index
- g:\Desktop\pathfinderApp\.agents\teamwork_preview_orchestrator_ocean_race\ORIGINAL_REQUEST.md — Original verbatim user request
- g:\Desktop\pathfinderApp\.agents\teamwork_preview_orchestrator_ocean_race\BRIEFING.md — Persistent briefing and workflow memory
- g:\Desktop\pathfinderApp\.agents\teamwork_preview_orchestrator_ocean_race\progress.md — Liveness and step tracking
- g:\Desktop\pathfinderApp\.agents\teamwork_preview_orchestrator_ocean_race\PROJECT.md — Global architecture, milestones and interfaces index
