const fs = require('fs');
const path = require('path');
const { spawn, execSync } = require('child_process');

// 1. Setup Java Environment
const javaBinPath = 'C:\\Program Files\\Android\\Android Studio\\jbr\\bin';
process.env.PATH = javaBinPath + ';' + process.env.PATH;
process.env.JAVA_HOME = 'C:\\Program Files\\Android\\Android Studio\\jbr';

console.log('Using Java from:', javaBinPath);

const projectRoot = 'g:\\Desktop\\pathfinderApp';
const functionsDir = path.join(projectRoot, 'functions');

// Function to find and kill processes on a port
function killPort(port) {
  try {
    const output = execSync(`netstat -ano`).toString();
    const lines = output.split('\n');
    const pids = new Set();
    for (const line of lines) {
      if (line.includes(`:${port}`) && line.includes('LISTENING')) {
        const parts = line.trim().split(/\s+/);
        const pid = parts[parts.length - 1];
        if (pid && pid !== '0') {
          pids.add(pid);
        }
      }
    }
    for (const pid of pids) {
      console.log(`Killing process ${pid} listening on port ${port}...`);
      try {
        execSync(`taskkill /f /pid ${pid}`);
      } catch (e) {
        console.log(`Failed to kill PID ${pid}:`, e.message);
      }
    }
  } catch (e) {
    console.log(`Error checking port ${port}:`, e.message);
  }
}

// Kill existing emulators
console.log('Stopping any existing emulators on ports...');
const portsToKill = [8089, 5001, 4000, 4400, 4401, 4001, 4500, 4501];
portsToKill.forEach(killPort);

// Now we can require firebase-admin from functions node_modules
const admin = require(path.join(functionsDir, 'node_modules', 'firebase-admin'));

// Configure admin SDK to connect to Emulator on port 8089
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8089';

// Initialize firebase admin
admin.initializeApp({
  projectId: 'pathfinderultrax'
});
const db = admin.firestore();

// 2. Start Firebase Emulators
console.log('Starting fresh Firebase Emulators...');
const emulatorProcess = spawn('npx', ['-y', 'firebase-tools@latest', 'emulators:start', '--only', 'firestore,functions'], {
  cwd: projectRoot,
  shell: true,
  env: process.env
});

let emulatorOutput = '';
emulatorProcess.stdout.on('data', (data) => {
  const str = data.toString();
  emulatorOutput += str;
  process.stdout.write('[Emulator] ' + str);
});

emulatorProcess.stderr.on('data', (data) => {
  process.stderr.write('[Emulator Error] ' + data.toString());
});

// Helper to kill emulator on exit
function cleanup() {
  console.log('Cleaning up emulator process...');
  try {
    execSync(`taskkill /pid ${emulatorProcess.pid} /f /t`);
  } catch (e) {
    emulatorProcess.kill();
  }
}

// 3. Wait for Emulators to start
async function waitForEmulator() {
  return new Promise((resolve, reject) => {
    const timeout = setTimeout(() => {
      cleanup();
      reject(new Error('Timeout waiting for emulator to start'));
    }, 60000); // 60s timeout

    const checkInterval = setInterval(async () => {
      try {
        await db.collection('test_ping').doc('ping').set({ ping: true, timestamp: Date.now() });
        clearInterval(checkInterval);
        clearTimeout(timeout);
        
        console.log('Firestore Emulator is writable. Waiting 20 seconds for Functions emulator to fully initialize triggers...');
        setTimeout(() => {
          console.log('Functions emulator triggers registered and active.');
          resolve();
        }, 20000);
      } catch (err) {
        // Not ready yet
      }
    }, 2000);
  });
}

// Matchmaking algorithm transcribed from Dart SquadService
async function matchmakeAndCreateSquad({
  founderUid,
  founderName,
  founderProfile,
  founderStage,
  squadName,
  tier
}) {
  const now = admin.firestore.Timestamp.now();

  // 1. Get candidate active, non-dev leagues (limit to 5)
  const candidates = await db.collection('leagues')
    .where('status', '==', 'active')
    .where('isDevLeague', '==', false)
    .where('tier', '==', tier)
    .where('memberCount', '<', 10)
    .limit(5)
    .get();

  let joinedLeagueId = null;

  // 2. Try to join existing candidate
  for (const doc of candidates.docs) {
    try {
      const success = await db.runTransaction(async (transaction) => {
        const leagueRef = db.collection('leagues').doc(doc.id);
        const leagueDoc = await transaction.get(leagueRef);
        if (!leagueDoc.exists) return false;

        const data = leagueDoc.data();
        const squadIds = data.squadIds ? [...data.squadIds] : [];
        const status = data.status || 'active';

        if (status !== 'active' || squadIds.length >= 10) {
          return false;
        }

        const squadRef = db.collection('squads').doc();
        squadIds.push(squadRef.id);

        const newEntry = {
          squadId: squadRef.id,
          squadName: squadName,
          emblemId: 1,
          weeklyXP: 0,
          totalLifetimeXP: 0,
          memberStages: [founderStage],
          memberProfiles: [founderProfile],
          shipUrl: 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp',
        };

        transaction.update(leagueRef, {
          squadIds: squadIds,
          [`squads.${squadRef.id}`]: newEntry,
          updatedAt: now,
          memberCount: admin.firestore.FieldValue.increment(1),
        });

        transaction.set(squadRef, {
          squadName: squadName,
          shortId: squadRef.id.substring(0, 4).toUpperCase(),
          emblemId: 1,
          memberUids: [founderUid],
          memberNames: [founderName],
          memberStages: [founderStage],
          memberProfiles: [founderProfile],
          activityBracket: 'A',
          currentLeagueId: doc.id,
          weeklyXP: 0,
          seasonNumber: 1,
          seasonStartedAt: now,
          status: 'active',
          createdAt: now,
          lastActivityAt: now,
          totalLifetimeXP: 0,
          shipUrl: 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp',
        });

        transaction.set(db.collection('users').doc(founderUid), {
          squadId: squadRef.id,
          currentLeagueId: doc.id,
        });

        return squadRef.id;
      });

      if (success) {
        joinedLeagueId = doc.id;
        break;
      }
    } catch (e) {
      console.log(`Transaction failed for league ${doc.id}:`, e.message);
    }
  }

  // 3. Fallback: Create new league
  if (!joinedLeagueId) {
    joinedLeagueId = await db.runTransaction(async (transaction) => {
      const newLeagueRef = db.collection('leagues').doc();
      const squadRef = db.collection('squads').doc();

      const newEntry = {
        squadId: squadRef.id,
        squadName: squadName,
        emblemId: 1,
        weeklyXP: 0,
        totalLifetimeXP: 0,
        memberStages: [founderStage],
        memberProfiles: [founderProfile],
        shipUrl: 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp',
      };

      transaction.set(newLeagueRef, {
        leagueId: newLeagueRef.id,
        weekNumber: 1,
        seasonNumber: 1,
        startAt: now,
        endAt: admin.firestore.Timestamp.fromDate(new Date(Date.now() + 7 * 24 * 60 * 60 * 1000)),
        squadIds: [squadRef.id],
        squads: { [squadRef.id]: newEntry },
        status: 'active',
        isDevLeague: false,
        createdAt: now,
        updatedAt: now,
        tier: tier,
        memberCount: 1,
      });

      transaction.set(squadRef, {
        squadName: squadName,
        shortId: squadRef.id.substring(0, 4).toUpperCase(),
        emblemId: 1,
        memberUids: [founderUid],
        memberNames: [founderName],
        memberStages: [founderStage],
        memberProfiles: [founderProfile],
        activityBracket: 'A',
        currentLeagueId: newLeagueRef.id,
        weeklyXP: 0,
        seasonNumber: 1,
        seasonStartedAt: now,
        status: 'active',
        createdAt: now,
        lastActivityAt: now,
        totalLifetimeXP: 0,
        shipUrl: 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp',
      });

      transaction.set(db.collection('users').doc(founderUid), {
        squadId: squadRef.id,
        currentLeagueId: newLeagueRef.id,
      });

      return newLeagueRef.id;
    });
  }

  return joinedLeagueId;
}

async function runTests() {
  console.log('\n--- RUNNING TESTS ---');
  const results = {
    matchmakingPartitioning: false,
    singleDocumentLeagueDesign: false,
    shipUrlUpgradeSquadDoc: false,
    shipUrlUpgradeLeagueDoc: false,
    squadLifetimeXpSyncInLeagueDoc: false,
    bugsDetected: []
  };

  // Clear collections for test isolation
  const collections = ['users', 'squads', 'leagues'];
  for (const col of collections) {
    const snap = await db.collection(col).get();
    const batch = db.batch();
    snap.docs.forEach(doc => batch.delete(doc.ref));
    await batch.commit();
  }
  console.log('Collections cleared.');

  // Test Case 2: Matchmaking Simulation (12 squads)
  console.log('\nTesting Matchmaking Simulation: 12 squads joining Bronze tier...');
  const leagueIds = [];
  const squadIds = [];

  for (let i = 1; i <= 12; i++) {
    const founderUid = `user_founder_${i}`;
    const squadName = `Squad ${i}`;
    const joinedLeagueId = await matchmakeAndCreateSquad({
      founderUid,
      founderName: `Founder ${i}`,
      founderProfile: `profile_${i}`,
      founderStage: 1,
      squadName,
      tier: 'Bronze'
    });
    leagueIds.push(joinedLeagueId);
    
    // Find the squad we just created for this user
    const userDoc = await db.collection('users').doc(founderUid).get();
    squadIds.push(userDoc.data().squadId);
  }

  // Get unique league documents
  const uniqueLeagues = [...new Set(leagueIds)];
  console.log(`Matchmaking assigned 12 squads to ${uniqueLeagues.length} leagues.`);

  // Verify there are exactly 2 leagues
  if (uniqueLeagues.length === 2) {
    // Fetch league contents
    const league1 = await db.collection('leagues').doc(uniqueLeagues[0]).get();
    const league2 = await db.collection('leagues').doc(uniqueLeagues[1]).get();

    const count1 = league1.data().memberCount;
    const count2 = league2.data().memberCount;

    console.log(`League 1 memberCount: ${count1}, squads: ${league1.data().squadIds.length}`);
    console.log(`League 2 memberCount: ${count2}, squads: ${league2.data().squadIds.length}`);

    // Assert partitioning is (10 and 2) or (2 and 10)
    const partitionOk = (count1 === 10 && count2 === 2) || (count1 === 2 && count2 === 10);
    if (partitionOk) {
      results.matchmakingPartitioning = true;
      console.log('✔ Matchmaking partitioning verified successfully!');
    } else {
      console.log('❌ Matchmaking partitioning failed: expected (10, 2) partition.');
    }
  } else {
    console.log(`❌ Matchmaking failed: expected 2 leagues, got ${uniqueLeagues.length}`);
  }

  // Test Case 1: Single Document League Verification (no subcollections under leagues)
  console.log('\nTesting Single Document League Verification...');
  let hasSubcollections = false;
  for (const leagueId of uniqueLeagues) {
    const docRef = db.collection('leagues').doc(leagueId);
    const subcollections = await docRef.listCollections();
    if (subcollections.length > 0) {
      hasSubcollections = true;
      console.log(`❌ League document ${leagueId} has subcollections: ${subcollections.map(c => c.id).join(', ')}`);
    }
  }
  if (!hasSubcollections) {
    results.singleDocumentLeagueDesign = true;
    console.log('✔ Single document league design verified! No subcollections found under leagues.');
  }

  // Test Case 3: Dynamic Ship URL Upgrade
  console.log('\nTesting Dynamic Ship URL Upgrade via Cloud Function...');
  const targetSquadId = squadIds[11];
  const targetLeagueId = leagueIds[11];

  console.log(`Target squad: ${targetSquadId} in league: ${targetLeagueId}`);
  
  // Verify initial ship URL is rowboat (Tier 1)
  let squadDoc = await db.collection('squads').doc(targetSquadId).get();
  console.log(`Initial ship URL: ${squadDoc.data().shipUrl}`);

  // Update totalLifetimeXP to 5000 (crosses 4900 Tier 2 threshold)
  console.log('Updating totalLifetimeXP to 5000 (threshold for Tier 2/C is 4900)...');
  await db.collection('squads').doc(targetSquadId).update({
    totalLifetimeXP: 5000
  });

  // Wait for Cloud Function to execute
  console.log('Waiting for Cloud Function trigger (25 seconds)...');
  await new Promise(r => setTimeout(r, 25000));

  // Retrieve squad and league doc to verify shipUrl upgraded
  squadDoc = await db.collection('squads').doc(targetSquadId).get();
  let leagueDoc = await db.collection('leagues').doc(targetLeagueId).get();

  console.log(`Updated squad shipUrl: ${squadDoc.data().shipUrl}`);
  console.log(`Updated squad totalLifetimeXP: ${squadDoc.data().totalLifetimeXP}`);
  console.log(`League entry shipUrl: ${leagueDoc.data().squads[targetSquadId].shipUrl}`);
  console.log(`League entry totalLifetimeXP: ${leagueDoc.data().squads[targetSquadId].totalLifetimeXP}`);

  if (squadDoc.data().shipUrl.includes('ship_c_rank')) {
    results.shipUrlUpgradeSquadDoc = true;
    console.log('✔ Tier 2 (ship_c_rank) upgrade in squad document verified successfully!');
  } else {
    console.log('❌ Tier 2 upgrade in squad document failed!');
  }

  if (leagueDoc.data().squads[targetSquadId].shipUrl === squadDoc.data().shipUrl) {
    results.shipUrlUpgradeLeagueDoc = true;
    console.log('✔ Tier 2 (ship_c_rank) upgrade in league document verified successfully!');
  } else {
    console.log('❌ Tier 2 upgrade in league document failed!');
  }

  if (leagueDoc.data().squads[targetSquadId].totalLifetimeXP === 5000) {
    results.squadLifetimeXpSyncInLeagueDoc = true;
    console.log('✔ Squad totalLifetimeXP is synchronized in league document!');
  } else {
    console.log('❌ Squad totalLifetimeXP is NOT synchronized in league document! (Bug Detected)');
    results.bugsDetected.push({
      type: 'SYNC_BUG',
      description: 'The Cloud Function onSquadUpdate fails to propagate the new totalLifetimeXP to the league document squads entry map when a squad\'s ship is upgraded.',
      squadDocXp: squadDoc.data().totalLifetimeXP,
      leagueDocXp: leagueDoc.data().squads[targetSquadId].totalLifetimeXP
    });
  }

  // Update totalLifetimeXP to 16000 (crosses 15000 Tier 3 threshold)
  console.log('\nUpdating totalLifetimeXP to 16000 (threshold for Tier 3/B is 15000)...');
  await db.collection('squads').doc(targetSquadId).update({
    totalLifetimeXP: 16000
  });

  console.log('Waiting for Cloud Function trigger (25 seconds)...');
  await new Promise(r => setTimeout(r, 25000));

  squadDoc = await db.collection('squads').doc(targetSquadId).get();
  leagueDoc = await db.collection('leagues').doc(targetLeagueId).get();

  console.log(`Updated squad shipUrl: ${squadDoc.data().shipUrl}`);
  console.log(`Updated squad totalLifetimeXP: ${squadDoc.data().totalLifetimeXP}`);
  console.log(`League entry shipUrl: ${leagueDoc.data().squads[targetSquadId].shipUrl}`);
  console.log(`League entry totalLifetimeXP: ${leagueDoc.data().squads[targetSquadId].totalLifetimeXP}`);

  if (squadDoc.data().shipUrl.includes('ship_b_rank') && leagueDoc.data().squads[targetSquadId].shipUrl === squadDoc.data().shipUrl) {
    console.log('✔ Tier 3 (ship_b_rank) upgrade verified successfully!');
  } else {
    console.log('❌ Tier 3 upgrade failed!');
  }

  console.log('\n--- TEST EXECUTION SUMMARY ---');
  console.log('Single Document League Design:    ', results.singleDocumentLeagueDesign ? 'PASS ✔' : 'FAIL ❌');
  console.log('Matchmaking Partitioning (10 & 2):', results.matchmakingPartitioning ? 'PASS ✔' : 'FAIL ❌');
  console.log('Ship URL Upgrade (Squad Doc):     ', results.shipUrlUpgradeSquadDoc ? 'PASS ✔' : 'FAIL ❌');
  console.log('Ship URL Upgrade (League Doc):    ', results.shipUrlUpgradeLeagueDoc ? 'PASS ✔' : 'FAIL ❌');
  console.log('Squad Lifetime XP Sync in League: ', results.squadLifetimeXpSyncInLeagueDoc ? 'PASS ✔' : 'FAIL ❌');
  
  if (results.bugsDetected.length > 0) {
    console.log('\nBugs Detected during test run:');
    results.bugsDetected.forEach((bug, index) => {
      console.log(`[BUG #${index + 1}] Type: ${bug.type}`);
      console.log(`  Description: ${bug.description}`);
      console.log(`  Squad Doc value: ${bug.squadDocXp}`);
      console.log(`  League Doc value: ${bug.leagueDocXp}`);
    });
  } else {
    console.log('\nNo bugs detected.');
  }

  // Save the summary results to a json file to be read by the reporter
  fs.writeFileSync(path.join(__dirname, 'test_results.json'), JSON.stringify(results, null, 2));
}

async function main() {
  try {
    await waitForEmulator();
    await runTests();
  } catch (err) {
    console.error('Test execution failed:', err);
    process.exitCode = 1;
  } finally {
    cleanup();
    process.exit();
  }
}

main();
