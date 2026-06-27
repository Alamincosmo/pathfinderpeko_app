// test_simulation.js
// Runs against the local Firestore/Functions emulator to verify database write counts.

process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8089';
process.env.FIREBASE_FUNCTIONS_EMULATOR_HOST = 'localhost:5001';

const admin = require('firebase-admin');

admin.initializeApp({
  projectId: 'pathfinderultrax'
});

const db = admin.firestore();

// Sleep utility
const sleep = (ms) => new Promise(resolve => setTimeout(resolve, ms));

async function runTest() {
  console.log('=== STARTING FIRESTORE WRITE COUNT VERIFICATION ===');

  const leagueId = 'test-league';
  const squad1Id = 'squad1';
  const squad2Id = 'squad2';

  const leagueRef = db.collection('leagues').doc(leagueId);
  const squad1Ref = db.collection('squads').doc(squad1Id);
  const squad2Ref = db.collection('squads').doc(squad2Id);

  // 1. Clean up and set up initial state
  console.log('Initializing database documents...');
  await db.recursiveDelete(leagueRef);
  await db.recursiveDelete(squad1Ref);
  await db.recursiveDelete(squad2Ref);

  const initialShipUrl = 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp';

  await squad1Ref.set({
    squadName: 'Squad One',
    currentLeagueId: leagueId,
    totalLifetimeXP: 0,
    weeklyXP: 0,
    shipUrl: initialShipUrl,
    memberUids: ['user1'],
  });

  await squad2Ref.set({
    squadName: 'Squad Two',
    currentLeagueId: leagueId,
    totalLifetimeXP: 0,
    weeklyXP: 0,
    shipUrl: initialShipUrl,
    memberUids: ['user2'],
  });

  await leagueRef.set({
    leagueId: leagueId,
    tier: 'Gold',
    status: 'active',
    memberCount: 2,
    squads: {
      [squad1Id]: {
        squadId: squad1Id,
        squadName: 'Squad One',
        weeklyXP: 0,
        totalLifetimeXP: 0,
        shipUrl: initialShipUrl,
      },
      [squad2Id]: {
        squadId: squad2Id,
        squadName: 'Squad Two',
        weeklyXP: 0,
        totalLifetimeXP: 0,
        shipUrl: initialShipUrl,
      }
    }
  });

  console.log('Database initialized.');
  await sleep(1000);

  // 2. Set up snapshot listeners to track writes
  let leagueWriteCount = 0;
  let squad1WriteCount = 0;
  let squad2WriteCount = 0;

  // We discard the first snapshot because it's the initial fetch, not a write event.
  let isLeagueFirst = true;
  let isSquad1First = true;
  let isSquad2First = true;

  const unsubscribeLeague = leagueRef.onSnapshot(doc => {
    if (isLeagueFirst) {
      isLeagueFirst = false;
    } else {
      leagueWriteCount++;
    }
  });

  const unsubscribeSquad1 = squad1Ref.onSnapshot(doc => {
    if (isSquad1First) {
      isSquad1First = false;
    } else {
      squad1WriteCount++;
    }
  });

  const unsubscribeSquad2 = squad2Ref.onSnapshot(doc => {
    if (isSquad2First) {
      isSquad2First = false;
    } else {
      squad2WriteCount++;
    }
  });

  console.log('Listeners registered. Simulating weekly XP updates...');

  // 3. Scenario A: Simulate 1000 weekly XP updates by updating ONLY the league document
  // (Zero extra writes for rank changes because ranks are calculated in-memory on the client)
  const iterations = 1000;
  for (let i = 0; i < iterations; i++) {
    const targetSquad = i % 2 === 0 ? squad1Id : squad2Id;
    await leagueRef.update({
      [`squads.${targetSquad}.weeklyXP`]: admin.firestore.FieldValue.increment(10)
    });
  }

  console.log('Simulation complete. Waiting for background triggers...');
  await sleep(3000); // Wait to ensure any function executions settle

  console.log('\n--- SCENARIO A RESULTS (Weekly XP Updates only) ---');
  console.log(`Expected League Writes: ${iterations}`);
  console.log(`Actual League Writes: ${leagueWriteCount}`);
  console.log(`Expected Squad 1 Writes: 0`);
  console.log(`Actual Squad 1 Writes: ${squad1WriteCount}`);
  console.log(`Expected Squad 2 Writes: 0`);
  console.log(`Actual Squad 2 Writes: ${squad2WriteCount}`);

  const totalWritesScenarioA = leagueWriteCount + squad1WriteCount + squad2WriteCount;
  console.log(`Total DB Writes for 1000 weekly XP updates: ${totalWritesScenarioA}`);

  // Reset counters for Scenario B
  leagueWriteCount = 0;
  squad1WriteCount = 0;
  squad2WriteCount = 0;

  console.log('\nSimulating squad updates (which trigger Cloud Functions)...');

  // 4. Scenario B: Simulate 10 updates to squad totalLifetimeXP
  // (Which will trigger the onSquadUpdate Cloud Function)
  const squadUpdates = 10;
  for (let i = 0; i < squadUpdates; i++) {
    await squad1Ref.update({
      totalLifetimeXP: admin.firestore.FieldValue.increment(500)
    });
    // Add small delay to let Cloud Function execute sequentially
    await sleep(200);
  }

  console.log('Squad updates complete. Waiting for functions to finish...');
  await sleep(4000);

  console.log('\n--- SCENARIO B RESULTS (Lifetime XP Updates triggering Cloud Function) ---');
  console.log(`Client updates sent: ${squadUpdates}`);
  console.log(`Actual Squad 1 Writes (includes client + CF updates): ${squad1WriteCount}`);
  console.log(`Actual League Writes (includes CF transaction updates): ${leagueWriteCount}`);
  console.log(`Total writes for ${squadUpdates} lifetime XP updates: ${squad1WriteCount + leagueWriteCount}`);

  // Unsubscribe listeners
  unsubscribeLeague();
  unsubscribeSquad1();
  unsubscribeSquad2();

  console.log('\nVerification test script finished.');
  process.exit(0);
}

runTest().catch(err => {
  console.error('Test execution failed:', err);
  process.exit(1);
});
