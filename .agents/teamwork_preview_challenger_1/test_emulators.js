const fs = require('fs');
const path = require('path');

const projectRoot = 'g:\\Desktop\\pathfinderApp';
const functionsDir = path.join(projectRoot, 'functions');

// Now we can require firebase-admin from functions node_modules
const admin = require(path.join(functionsDir, 'node_modules', 'firebase-admin'));

// Configure admin SDK to connect to Emulator on port 8089
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8089';

// Initialize firebase admin
admin.initializeApp({
  projectId: 'pathfinderultrax'
});
const db = admin.firestore();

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
  if (uniqueLeagues.length !== 2) {
    throw new Error(`Matchmaking failed: expected 2 leagues, got ${uniqueLeagues.length}`);
  }

  // Fetch league contents
  const league1 = await db.collection('leagues').doc(uniqueLeagues[0]).get();
  const league2 = await db.collection('leagues').doc(uniqueLeagues[1]).get();

  const count1 = league1.data().memberCount;
  const count2 = league2.data().memberCount;

  console.log(`League 1 memberCount: ${count1}, squads: ${league1.data().squadIds.length}`);
  console.log(`League 2 memberCount: ${count2}, squads: ${league2.data().squadIds.length}`);

  // Assert partitioning is (10 and 2) or (2 and 10)
  const partitionOk = (count1 === 10 && count2 === 2) || (count1 === 2 && count2 === 10);
  if (!partitionOk) {
    throw new Error(`Matchmaking partitioning failed: expected (10, 2) partition, got (${count1}, ${count2})`);
  }
  console.log('✔ Matchmaking partitioning verified successfully!');

  // Test Case 1: Single Document League Verification (no subcollections under leagues)
  console.log('\nTesting Single Document League Verification...');
  for (const leagueId of uniqueLeagues) {
    const docRef = db.collection('leagues').doc(leagueId);
    const subcollections = await docRef.listCollections();
    if (subcollections.length > 0) {
      throw new Error(`League document ${leagueId} has subcollections: ${subcollections.map(c => c.id).join(', ')}`);
    }
  }
  console.log('✔ Single document league design verified! No subcollections found under leagues.');

  // Test Case 3: Dynamic Ship URL Upgrade
  console.log('\nTesting Dynamic Ship URL Upgrade via Cloud Function...');
  // Let's pick the last squad (squad 12) in League 2
  const targetSquadId = squadIds[11];
  const targetLeagueId = leagueIds[11];

  console.log(`Target squad: ${targetSquadId} in league: ${targetLeagueId}`);
  
  // Verify initial ship URL is rowboat (Tier 1)
  let squadDoc = await db.collection('squads').doc(targetSquadId).get();
  console.log(`Initial ship URL: ${squadDoc.data().shipUrl}`);
  if (!squadDoc.data().shipUrl.includes('rowboat')) {
    throw new Error(`Initial shipUrl is not rowboat: ${squadDoc.data().shipUrl}`);
  }

  // Update totalLifetimeXP to 5000 (crosses 4900 Tier 2 threshold)
  console.log('Updating totalLifetimeXP to 5000 (threshold for Tier 2/C is 4900)...');
  await db.collection('squads').doc(targetSquadId).update({
    totalLifetimeXP: 5000
  });

  // Wait for Cloud Function to execute
  console.log('Waiting for Cloud Function trigger (4 seconds)...');
  await new Promise(r => setTimeout(r, 4500));

  // Retrieve squad and league doc to verify shipUrl upgraded
  squadDoc = await db.collection('squads').doc(targetSquadId).get();
  let leagueDoc = await db.collection('leagues').doc(targetLeagueId).get();

  console.log(`Updated squad shipUrl: ${squadDoc.data().shipUrl}`);
  console.log(`Updated squad totalLifetimeXP: ${squadDoc.data().totalLifetimeXP}`);
  console.log(`League entry shipUrl: ${leagueDoc.data().squads[targetSquadId].shipUrl}`);
  console.log(`League entry totalLifetimeXP: ${leagueDoc.data().squads[targetSquadId].totalLifetimeXP}`);

  if (!squadDoc.data().shipUrl.includes('ship_c_rank')) {
    throw new Error(`shipUrl did not upgrade to Tier 2 (ship_c_rank): ${squadDoc.data().shipUrl}`);
  }
  if (leagueDoc.data().squads[targetSquadId].shipUrl !== squadDoc.data().shipUrl) {
    throw new Error('League document squad shipUrl does not match squad document!');
  }
  if (leagueDoc.data().squads[targetSquadId].totalLifetimeXP !== 5000) {
    throw new Error('League document squad totalLifetimeXP was not updated to 5000!');
  }
  console.log('✔ Tier 2 (ship_c_rank) upgrade verified successfully!');

  // Update totalLifetimeXP to 16000 (crosses 15000 Tier 3 threshold)
  console.log('\nUpdating totalLifetimeXP to 16000 (threshold for Tier 3/B is 15000)...');
  await db.collection('squads').doc(targetSquadId).update({
    totalLifetimeXP: 16000
  });

  console.log('Waiting for Cloud Function trigger (4 seconds)...');
  await new Promise(r => setTimeout(r, 4500));

  squadDoc = await db.collection('squads').doc(targetSquadId).get();
  leagueDoc = await db.collection('leagues').doc(targetLeagueId).get();

  console.log(`Updated squad shipUrl: ${squadDoc.data().shipUrl}`);
  console.log(`Updated squad totalLifetimeXP: ${squadDoc.data().totalLifetimeXP}`);
  console.log(`League entry shipUrl: ${leagueDoc.data().squads[targetSquadId].shipUrl}`);

  if (!squadDoc.data().shipUrl.includes('ship_b_rank')) {
    throw new Error(`shipUrl did not upgrade to Tier 3 (ship_b_rank): ${squadDoc.data().shipUrl}`);
  }
  if (leagueDoc.data().squads[targetSquadId].shipUrl !== squadDoc.data().shipUrl) {
    throw new Error('League document squad shipUrl does not match squad document!');
  }
  console.log('✔ Tier 3 (ship_b_rank) upgrade verified successfully!');

  console.log('\nALL TESTS PASSED SUCCESSFULLY! 🎉');
}

async function main() {
  try {
    await runTests();
  } catch (err) {
    console.error('Test execution failed:', err);
    process.exitCode = 1;
  } finally {
    process.exit();
  }
}

main();
