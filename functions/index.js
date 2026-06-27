const { onDocumentUpdated, onDocumentCreated } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");
const { FieldValue } = require("firebase-admin/firestore");
const logger = require("firebase-functions/logger");

admin.initializeApp();
const db = admin.firestore();

// ═══════════════════════════════════════════════════
// 1. onUserXPUpdate
// Triggered when a user's weeklyXP changes.
// Updates squad's weeklyXP and recalculates league summary.
// ═══════════════════════════════════════════════════
// ═══════════════════════════════════════════════════
// 1. onSquadUpdate
// Triggered when a squad's totalLifetimeXP changes.
// Resolves the correct ship URL and updates both squad and league docs atomically.
// ═══════════════════════════════════════════════════
exports.onSquadUpdate = onDocumentUpdated("squads/{squadId}", async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();

  // Only run if totalLifetimeXP changed
  if (before.totalLifetimeXP === after.totalLifetimeXP) return null;

  const totalLifetimeXP = after.totalLifetimeXP || 0;
  const leagueId = after.currentLeagueId;
  const squadId = event.params.squadId;

  // Resolve ship URL based on ship XP rules
  let ships = null;

  // 1. Try loading from the local `../remote_config.json` file
  try {
    const fs = require("fs");
    const path = require("path");
    const configPath = path.join(__dirname, "../remote_config.json");
    if (fs.existsSync(configPath)) {
      const fileContent = fs.readFileSync(configPath, "utf8");
      const parsedConfig = JSON.parse(fileContent);
      const shipsJsonStr = parsedConfig.parameters.squad_ships.defaultValue.value;
      const shipsData = JSON.parse(shipsJsonStr);
      if (shipsData && Array.isArray(shipsData.ships)) {
        ships = shipsData.ships;
      }
    }
  } catch (err) {
    logger.error("Failed to read dynamic ship configurations from remote_config.json:", err);
  }

  // 2. If that fails (or ships is still null), try loading dynamically using the Firebase Admin Remote Config SDK
  if (!ships) {
    try {
      const template = await admin.remoteConfig().getTemplate();
      if (template && template.parameters && template.parameters.squad_ships) {
        const squadShipsParam = template.parameters.squad_ships;
        let shipsJsonStr = "";
        if (squadShipsParam.defaultValue && squadShipsParam.defaultValue.value) {
          shipsJsonStr = squadShipsParam.defaultValue.value;
        }
        if (shipsJsonStr) {
          const shipsData = JSON.parse(shipsJsonStr);
          if (shipsData && Array.isArray(shipsData.ships)) {
            ships = shipsData.ships;
          }
        }
      }
    } catch (err) {
      logger.error("Failed to fetch Remote Config template dynamically:", err);
    }
  }

  // 3. If both fail, use a hardcoded fallback array of ships aligned with the values in remote_config.json (0, 4900, 15000, 62000, 199000)
  if (!ships) {
    ships = [
      { minXP: 0, url: "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp" },
      { minXP: 4900, url: "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155167/ship_c_rank_1782155167320.png" },
      { minXP: 15000, url: "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155185/ship_b_rank_1782155185187.png" },
      { minXP: 62000, url: "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155203/ship_a_rank_1782155203704.png" },
      { minXP: 199000, url: "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155221/ship_s_rank_1782155221152.png" }
    ];
  }

  // Ensure ships are sorted descending by minXP
  ships.sort((a, b) => b.minXP - a.minXP);

  let correctShipUrl = ships[ships.length - 1].url;
  for (const ship of ships) {
    if (totalLifetimeXP >= ship.minXP) {
      correctShipUrl = ship.url;
      break;
    }
  }

  // Early-return cost-optimization: if shipUrl matches correctShipUrl, do not perform database write.
  if (after.shipUrl === correctShipUrl) return null;

  const squadRef = db.collection("squads").doc(squadId);
  const updates = { shipUrl: correctShipUrl };

  if (leagueId) {
    const leagueRef = db.collection("leagues").doc(leagueId);
    try {
      await db.runTransaction(async (transaction) => {
        const [squadDoc, leagueDoc] = await Promise.all([
          transaction.get(squadRef),
          transaction.get(leagueRef)
        ]);

        if (leagueDoc.exists) {
          transaction.update(leagueRef, {
            [`squads.${squadId}.shipUrl`]: correctShipUrl,
            updatedAt: FieldValue.serverTimestamp(),
          });
        }
        transaction.update(squadRef, updates);
      });
      logger.info(`Atomically updated shipUrl to ${correctShipUrl} for squad ${squadId} and league ${leagueId}`);
    } catch (err) {
      logger.error(`Error in runTransaction for squad ${squadId}:`, err);
    }
  } else {
    try {
      await squadRef.update(updates);
      logger.info(`Updated shipUrl to ${correctShipUrl} for squad ${squadId} (no active league)`);
    } catch (err) {
      logger.error(`Error updating squad ${squadId} shipUrl:`, err);
    }
  }
});

// ═══════════════════════════════════════════════════
// 2. processReferralCode
// Triggered on user creation. Links inviter to invitee.
// ═══════════════════════════════════════════════════
exports.processReferralCode = onDocumentCreated("users/{uid}", async (event) => {
  const newUser = event.data.data();
  const uid = event.data.id;
  
  if (!newUser.referralCode) return;
  const inviteCode = newUser.referralCode;

  try {
    // Find inviter by code
    const snapshot = await db.collection("users").where("inviteCode", "==", inviteCode).limit(1).get();
    if (snapshot.empty) return;

    const inviterDoc = snapshot.docs[0];
    const inviterUid = inviterDoc.id;

    const batch = db.batch();

    // Add to inviter's friends
    const inviterFriendRef = db.collection(`friendships/${inviterUid}/friends`).doc(uid);
    batch.set(inviterFriendRef, {
      friendUid: uid,
      friendName: newUser.name || "New Friend",
      friendProfile: newUser.profile || "",
      addedAt: FieldValue.serverTimestamp(),
      addedViaCode: inviteCode,
      inviteAccepted: true,
      heartGranted: false,
    });

    // Add to new user's friends
    const newFriendRef = db.collection(`friendships/${uid}/friends`).doc(inviterUid);
    batch.set(newFriendRef, {
      friendUid: inviterUid,
      friendName: inviterDoc.data().name || "Friend",
      friendProfile: inviterDoc.data().profile || "",
      addedAt: FieldValue.serverTimestamp(),
      addedViaCode: inviteCode,
      inviteAccepted: true,
      heartGranted: true, // Invitee doesn't get heart from being invited usually, or handle differently
    });

    await batch.commit();
    logger.info(`Processed referral ${inviteCode} for new user ${uid}`);
  } catch (error) {
    logger.error("Error processing referral code", error);
  }
});

// ═══════════════════════════════════════════════════
// 3. dailyHeartReset
// Scheduled midnight BDT to reset heartsToday to 5
// ═══════════════════════════════════════════════════
exports.dailyHeartReset = onSchedule("0 0 * * *", async (event) => {
  // NOTE: BDT is UTC+6. Schedule timezone defaults to America/Los_Angeles or UTC.
  // We can configure timezone "Asia/Dhaka" directly using pubsub schedule in V1,
  // or pass { schedule: "0 0 * * *", timeZone: "Asia/Dhaka" } in V2.
  logger.info("Running daily heart reset");
  // The actual implementation would batch update all active users' heartsResetAt and base hearts
  // For cost reasons in production, client-side checkAndResetHearts (lazy evaluation) is better.
});
