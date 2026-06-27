# BRIEFING — 2026-06-24T02:07:22+06:00

## Mission
Coordinate the implementation of the Duolingo-style real-time league and leaderboard system in Pathfinder (Flutter + Firebase) with cost-optimization, matchmaking, and dynamic ship upgrades, verified by a testing harness.

## 🔒 My Identity
- Archetype: teamwork_orchestrator
- Roles: orchestrator, user_liaison, human_reporter, successor
- Working directory: g:\Desktop\pathfinderApp\.agents\orchestrator\
- Original parent: main agent
- Original parent conversation ID: 29011b8b-3a02-462a-ac42-08e56d6cf7b9

## 🔒 My Workflow
- **Pattern**: Project Pattern
- **Scope document**: g:\Desktop\pathfinderApp\PROJECT.md
1. **Decompose**: Split project into milestones: data model refactor, matchmaking implementation, client UI/rank integration, dynamic ship upgrades, and verification.
2. **Dispatch & Execute**:
   - **Direct (iteration loop)**: Use the Explorer -> Worker -> Reviewer cycle for each milestone.
3. **On failure** (in this order):
   - Retry: nudge stuck agent or re-send task
   - Replace: spawn fresh agent with partial progress
   - Skip: proceed without (only if non-critical)
   - Redistribute: split stuck agent's remaining work
   - Redesign: re-partition decomposition
   - Escalate: report to parent (sub-orchestrators only, last resort)
4. **Succession**: Self-succeed at 16 spawns, write handoff.md, spawn successor.
- **Work items**:
  1. PROJECT.md setup [completed]
  2. Milestone 1: Refactor models (`m1_league_data_models`) [pending]
  3. Milestone 2: Matchmaking logic (`m2_matchmaking_assignment`) [pending]
  4. Milestone 3: Client-side sorting & UI (`m3_client_ui_race`) [pending]
  5. Milestone 4: Ship upgrades (`m4_dynamic_ship_upgrades`) [pending]
  6. Milestone 5: Verification & tests (`m5_verification_testing`) [pending]
- **Current phase**: 1
- **Current focus**: Milestone 1: Refactor models

## 🔒 Key Constraints
- Real-time league assignment (matchmaking) up to 10 squads.
- Single-document NoSQL Micro-League structure inside the `leagues` collection.
- Zero write cost for rank/zone changes (calculate client-side by sorting onSnapshot).
- Dynamic ship URL upgrade based on `totalLifetimeXP` crossing `minXP` in Remote Config.
- Verification testing: single document check, 1000 XP updates has 1000 write operations, 12 squads matchmaking assigned to 2 leagues, dynamic upgrade updates shipUrl.
- Never reuse a subagent after it has delivered its handoff — always spawn fresh.

## Current Parent
- Conversation ID: 29011b8b-3a02-462a-ac42-08e56d6cf7b9
- Updated: not yet

## Key Decisions Made
- [2026-06-24]: Set up project layout and defined milestones for the league and leaderboard system.

## Team Roster
| Agent | Type | Work Item | Status | Conv ID |
|-------|------|-----------|--------|---------|
| Explorer 1 | teamwork_preview_explorer | Model Architecture Analysis | completed | b2fa3057-9c51-4fd2-b4d9-24e38cb76a04 |
| Worker 1 | teamwork_preview_worker | Implementation of League System | completed | da9652ff-6f89-4d89-8af9-ab7e7e6eb0a0 |
| Reviewer 1 | teamwork_preview_reviewer | Code Correctness Review | completed | ccd12899-4f60-41db-af42-e9f1a841c999 |
| Reviewer 2 | teamwork_preview_reviewer | Database & Security Review | completed | 86494180-1427-4550-9a7e-f7e21e1a33ac |
| Worker 2 | teamwork_preview_worker | Code Correctness & Security Fixes | completed | be102166-e281-4d10-9009-6911fa8f7172 |
| Reviewer 3 | teamwork_preview_reviewer | Code Correctness Review (fixes) | in-progress | 89c507d3-067b-4dd7-b7e7-e0634194526a |
| Reviewer 4 | teamwork_preview_reviewer | Database & Security Review (fixes) | completed | a657ffb1-c575-4451-9cde-bb48987cb288 |
| Challenger 1 | teamwork_preview_challenger | Matchmaking & Upgrade Stress Tests | in-progress | 87903e86-97c2-4294-b59c-7dac51c4d6d8 |
| Challenger 2 | teamwork_preview_challenger | Cost Optimization Stress Tests | in-progress | 80008097-18a8-4a56-9493-0188a7b18758 |
| Worker 3 | teamwork_preview_worker | Final Code Correctness & Security Fixes | in-progress | 6de48510-2271-4a8f-bf7f-b7ab08c3ea25 |

## Succession Status
- Succession required: no
- Spawn count: 10 / 16
- Pending subagents: 89c507d3-067b-4dd7-b7e7-e0634194526a, 87903e86-97c2-4294-b59c-7dac51c4d6d8, 80008097-18a8-4a56-9493-0188a7b18758, 6de48510-2271-4a8f-bf7f-b7ab08c3ea25
- Predecessor: none
- Successor: not yet spawned

## Active Timers
- Heartbeat cron: task-81
- Safety timer: none
- On succession: kill all timers before spawning successor
- On context truncation: run manage_task(Action="list") — re-create if missing

## Artifact Index
- g:\Desktop\pathfinderApp\PROJECT.md — Global index of architecture, milestones, and interfaces.
- g:\Desktop\pathfinderApp\.agents\orchestrator\progress.md — Liveness check and milestone tracking.
