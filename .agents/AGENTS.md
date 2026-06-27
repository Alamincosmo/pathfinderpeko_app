### Proactive Firebase Rules Management
Whenever tasked with adding, writing, or modifying database structures (e.g., creating new collections or document types in Firestore):
1. **Always check the existing rules first:** Review `firestore.rules` to see if the new or modified database operations are permitted.
2. **Automatically update rules:** If the operations are blocked by existing rules, immediately modify `firestore.rules` to securely grant the necessary access.
3. **Deploy or notify:** If applicable, deploy the updated rules using the Firebase CLI (`firebase deploy --only firestore:rules`), or ensure the new rules are saved locally and ready for deployment. Do not wait for the user to explicitly ask for rule updates.

### Universal UI Aesthetics: Duolingo 3D Cartoon Style
Whenever creating or updating UI screens, strictly adhere to a "Duolingo-style" 3D cartoonish aesthetic. Always prioritize the green and blue color palette for the primary theme. Use thick borders, rounded corners, subtle bottom shadows to create a 3D "pushed" effect, and vibrant, solid colors for buttons and containers. Include micro-animations like bouncy 3D progress bars or smooth scaling effects whenever loading or waiting states are required. Never use flat, generic, or boring UI designs. Always aim for a premium, playful, and gamified look.

### Pathfinder Firebase Architecture Rules (Cost Optimization)
Whenever working on Pathfinder's Firebase/Firestore features, ALWAYS enforce these rules to stay within the $20/month budget for 10,000 users:

1. **onSnapshot Usage Rule:** NEVER use `onSnapshot` / `listenToLeague()` on shared league documents where multiple users listen simultaneously. League leaderboard page must use `get()` once + pull-to-refresh pattern. `onSnapshot` is ONLY allowed on the user's OWN squad document (`squads/{mySquadId}`). Reason: 1 write to a shared doc triggers N reads (one per active listener), multiplying cost by the number of active listeners — this can turn a $2 feature into an $800 bill.

2. **WriteBatch Pattern Rule:** ALL XP updates must use a single atomic `WriteBatch` that updates `users/{uid}`, `squads/{squadId}`, AND `leagues/{leagueId}` simultaneously using `FieldValue.increment()`. NEVER use N+1 query patterns (e.g., looping Firestore reads per member to recalculate totals). The `recalculateSquadXP()` anti-pattern (reading each member's doc separately) is forbidden.

3. **Config Data Storage Rule:** Static config data (ship levels, XP thresholds, asset URLs) must be stored in GitHub JSON + jsDelivr CDN, cached locally in Hive. NEVER store long asset URL strings in Firestore; store integer level/tier numbers instead and resolve URLs client-side from the cached JSON. Firebase Remote Config `minimumFetchInterval` must NEVER be `Duration.zero` in production — use `Duration(hours: 12)` minimum to avoid quota exhaustion.

4. **Hive Cache-First Rule:** All Firestore reads must be cached in Hive immediately after fetching. UI always reads from Hive first (0ms instant display), then Firestore refresh happens in the background (Optimistic UI pattern).

5. **Cost Estimation Rule:** Before implementing any new real-time feature, calculate its estimated monthly cost: `(events/day × active_listeners × 30 × $0.06/100K reads)`. If a single feature exceeds $5/month, redesign it before writing any code.
