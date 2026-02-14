import { Request, Response } from 'express';
import { db, rtdb } from '../config/firebase';
import { getDistance } from 'geolib';

/**
 * SAMPLE JSON PAYLOAD FOR POST /api/admin/add-clue
 * {
 * "cid": "1",
 * "clue": "I am tall and made of iron...",
 * "clue_type": "text",  // or 'image', 'video'
 * "hint1": "Look towards the sea",
 * "hint1_type": "text",
 * "hint2": "https://example.com/hint2.jpg",
 * "hint2_type": "image",
 * "lat": 18.9217,
 * "long": 72.8332
 * }
 */

// --- HELPER 1: Add Clue to Firestore (Static Content) ---
const addClueFirestore = async (cid: string, data: any) => {
  try {
    const docRef = db.collection('clues').doc(cid);

    const doc = await docRef.get();
    if (doc.exists) {
      console.log(`Clue ${cid} already exists in Firestore. Overwriting...`);
    }

    await docRef.set({
      cid: cid,
      clue: data.clue,
      clue_type: data.clue_type || "text",
      
      hint1: data.hint1 || "",
      hint1_type: data.hint1_type || "text",
      
      hint2: data.hint2 || "",
      hint2_type: data.hint2_type || "text",
      
      location: {
        lat: data.lat,
        long: data.long 
      },
      updated_at: new Date().toISOString()
    });

    return 1; // Success
  } catch (error) {
    console.error("Firestore Clue Error:", error);
    return -999;
  }
};

// --- HELPER 2: Add Clue to Realtime DB (For Meter Logic) ---
const addClueRT = async (cid: string, data: any) => {
  try {
    const ref = rtdb.ref(`clues/${cid}`);

    // We only need coordinates here for the "getMeterReading" function.
    // Storing text here is wasteful and duplicate.
    await ref.set({
      lat: data.lat,
      long: data.long
    });
    
  } catch (error) {
    console.error("RTDB Clue Error:", error);
    throw error;
  }
};

export const addClue = async (req: Request, res: Response) => {
  try {
    const { cid, ...data } = req.body;

    // Validation
    if (!cid || !data.clue || data.lat === undefined || data.long === undefined) {
      return res.status(400).json({ 
        status: "0", 
        message: "Missing required fields (cid, clue, lat, long)" 
      });
    }

    // 1. Add to Firestore (Content)
    const status = await addClueFirestore(cid, data);
    if (status === -999) {
      return res.status(500).json({ status: "0", message: "Database Error (Firestore)" });
    }

    // 2. Add to Realtime Database (Coordinates only)
    await addClueRT(cid, data);

    res.status(201).json({ 
      status: "1", 
      message: "Clue added successfully", 
      clue_id: cid 
    });

  } catch (error: any) {
    console.error("Error in addClue:", error);
    res.status(500).json({ 
      status: "0", 
      message: "Internal server error", 
      error: error.message 
    });
  }
};

export const getGameTime = async (req: Request, res: Response) => {
  try {
    const snap = await rtdb.ref("start_datetime").once('value');
    
    if (!snap.exists()) {
      return res.json({ status: "0", message: "Start time not configured" });
    }

    let dbTimeStr = snap.val(); 
    // console.log(`[TIME_SYNC] Raw DB String: ${dbTimeStr}`);

    if (!dbTimeStr.endsWith('Z') && !dbTimeStr.includes('+')) {
       dbTimeStr = `${dbTimeStr}+05:30`;
    }
    
    const targetDate = new Date(dbTimeStr); 
    const serverNow = new Date();          

    let remainingSeconds = Math.floor((targetDate.getTime() - serverNow.getTime()) / 1000);

    if (remainingSeconds < 0) remainingSeconds = 0;

    const readableIST = serverNow.toLocaleString("en-US", { 
        timeZone: "Asia/Kolkata",
        hour12: true,
        year: 'numeric', month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit', second: '2-digit'
    });

    res.json({
      status: "1",
      data: {
        server_time_ist: readableIST,   
        target_time_iso: dbTimeStr,     
        remaining_seconds: remainingSeconds 
      }
    });

  } catch (error) {
    console.error("Time Sync Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const getNextClue = async (req: Request, res: Response) => {
  try {
    const tid = req.user.tid; 
    const teamRef = rtdb.ref(`teams/${tid}`);
    const teamSnap = await teamRef.once('value');
    if (!teamSnap.exists()) return res.status(404).json({ status: "0", message: "Team not found" });

    // Sanitize
    const teamData = await sanitizeTeamState(teamRef, teamSnap.val());
    
    const currentClueNo = teamData.current_clue_no || 1;

    // ✅ CHECK FOR VICTORY
    // Fetch 'last_clue' from settings (default to 12 if missing)
    const settingsSnap = await rtdb.ref('last_clue').once('value');
    const lastClue = settingsSnap.exists() ? Number(settingsSnap.val()) : 12;

    // If current clue > last clue, the race is over!
    if (currentClueNo > lastClue) {
        return res.json({ 
            status: "2", 
            message: "VICTORY! You have completed the race.",
            final_balance: teamData.balance || 0
        });
    }

    // ... (Existing logic for finding next clue) ...
    const route = teamData.route || 1; 
    const targetCid = `${currentClueNo}${route}`;

    const clueDoc = await db.collection('clues').doc(targetCid).get();
    if (!clueDoc.exists) return res.status(404).json({ status: "0", message: "Clue content missing in DB" });

    const clueData = clueDoc.data();
    const isH1Unlocked = teamData.hint_1 && teamData.hint_1 !== "-999";
    const isH2Unlocked = teamData.hint_2 && teamData.hint_2 !== "-999";

    res.json({
      status: "1",
      data: {
        cid: targetCid,
        clue: clueData?.clue,
        clue_type: clueData?.clue_type || "text",
        hint1: isH1Unlocked ? clueData?.hint1 : null, 
        hint1_type: clueData?.hint1_type || "text", 
        hint2: isH2Unlocked ? clueData?.hint2 : null,
        hint2_type: clueData?.hint2_type || "text",
      }
    });
  } catch (error) {
    console.error("Get Clue Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const getMeterReading = async (req: Request, res: Response) => {
  try {
    const tid = req.user.tid;
    const { curr_lat, curr_lng } = req.body;

    if (!curr_lat || !curr_lng) {
      return res.status(400).json({ status: "0", message: "Location required" });
    }

    const teamRef = rtdb.ref(`teams/${tid}`);
    const teamSnap = await teamRef.once('value');
    if (!teamSnap.exists()) return res.status(404).json({ status: "0", message: "Team not found" });
    const teamData = await sanitizeTeamState(teamRef, teamSnap.val());

    // OPTIMIZATION LOGIC 
    // We only write to the DB if the team has moved > 10 meters.
    // This reduces DB writes by ~90% while keeping data accurate enough for validation.
    
    const lastLat = teamData.last_lat || 0;
    const lastLng = teamData.last_lng || 0;

    const distMoved = getDistance(
       { latitude: lastLat, longitude: lastLng },
       { latitude: curr_lat, longitude: curr_lng }
    );

    // Write ONLY if moved significantly OR if this is the first time (lastLat == 0)
    if (distMoved > 10 || lastLat === 0) {
        await teamRef.update({
          last_lat: curr_lat,
          last_lng: curr_lng,
          last_seen: new Date().toISOString()
        });
    }


    // 1. Sabotage Check
    if (teamData.is_meter_off === true) {
      return res.json({ 
          status: "1", 
          distance: 9999, 
          message: "METER JAMMED",
          sabotage: true 
      });
    }

    // 2. Identify Target
    const currentClueNo = teamData.current_clue_no || 1;
    const route = teamData.route || 1;
    const targetCid = `${currentClueNo}${route}`;

    // 3. Fetch Target Coordinates (Optimized: Read from RTDB, not Firestore, for speed)
    const clueSnap = await rtdb.ref(`clues/${targetCid}`).once('value');
    
    if (!clueSnap.exists()) {
      return res.json({ status: "1", distance: 0, message: "No active target" }); 
    }

    const clueData = clueSnap.val();
    
    // 4. Calculate Distance
    const distance = getDistance(
      { latitude: curr_lat, longitude: curr_lng },
      { latitude: clueData.lat, longitude: clueData.long }
    );

    res.json({
      status: "1",
      distance: distance,
    });

  } catch (error) {
    console.error("Meter Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const buyHint = async (req: Request, res: Response) => {
  try {
    const tid = req.user.tid;
    const { hint_no } = req.body; 

    if (!hint_no || (hint_no !== 1 && hint_no !== 2)) {
      return res.status(400).json({ status: "0", message: "Invalid hint number" });
    }

    const teamRef = rtdb.ref(`teams/${tid}`);
    const snap = await teamRef.once('value');
    if (!snap.exists()) return res.status(404).json({ status: "0", message: "Team not found" });
    const teamData = await sanitizeTeamState(teamRef, snap.val());

    const freezeStatus = isTeamFrozen(teamData);
    if (freezeStatus.isFrozen) {
      return res.json({ status: "0", message: `System Frozen! Wait ${freezeStatus.remaining}s` });
    }

    // 1. Check if already unlocked
    if (teamData[`hint_${hint_no}`] && teamData[`hint_${hint_no}`] !== "-999") {
      return res.json({ status: "0", message: "Hint already unlocked" });
    }

    // 2. CHECK LOCK TIMER (New Logic)
    const lastSolved = teamData.prev_clue_solved_timestamp;
    const now = new Date();
    const prev = new Date(lastSolved);
    const diffMinutes = (now.getTime() - prev.getTime()) / 60000; 
    
    // Hint 1: Locked for 5 Minutes
    if (hint_no === 1 && diffMinutes < 5) {
       const waitTime = Math.ceil(5 - diffMinutes);
       return res.json({ status: "0", message: `Hint 1 is locked. Wait ${waitTime} mins.` });
    }

    // Hint 2: Locked for 10 Minutes
    if (hint_no === 2 && diffMinutes < 10) {
       const waitTime = Math.ceil(10 - diffMinutes);
       return res.json({ status: "0", message: `Hint 2 is locked. Wait ${waitTime} mins.` });
    }

    // 3. COST IS FIXED AT 100
    const cost = 100;

    // 4. Check Balance
    if (teamData.balance < cost) {
      return res.json({ status: "0", message: `Need ${cost} pts (You have ${teamData.balance})` });
    }

    // 5. Fetch Content
    const currentClueNo = teamData.current_clue_no || 1;
    const route = teamData.route || 1;
    const targetCid = `${currentClueNo}${route}`;
    
    const clueDoc = await db.collection('clues').doc(targetCid).get();
    const clueData = clueDoc.data();

    // 6. Deduct & Unlock
    await teamRef.update({
      balance: teamData.balance - cost,
      [`hint_${hint_no}`]: "UNLOCKED" 
    });

    res.json({ 
      status: "1", 
      message: "Hint Unlocked", 
      cost_deducted: cost,
      data: {
        content: hint_no === 1 ? clueData?.hint1 : clueData?.hint2,
        type: hint_no === 1 ? (clueData?.hint1_type || "text") : (clueData?.hint2_type || "text")
      }
    });

  } catch (error) {
    console.error("Buy Hint Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const usePowerUp = async (req: Request, res: Response) => {
  try {
    const tid = req.user.tid; // My Team ID
    const { power_id, target_tid } = req.body; 

    if (!power_id) return res.status(400).json({ status: "0", message: "Missing PowerUp ID" });

    const myTeamRef = rtdb.ref(`teams/${tid}`);
    const mySnap = await myTeamRef.once('value');
    if (!mySnap.exists()) return res.status(404).json({ status: "0", message: "My team not found" });
    
    const myData = await sanitizeTeamState(myTeamRef, mySnap.val());
    const myBalance = myData.balance || 0;

    const freezeStatus = isTeamFrozen(myData);
    if (freezeStatus.isFrozen) {
        if (power_id !== 'reverseFreezeTeam') {
            return res.json({ status: "0", message: `You are Frozen! Cannot use PowerUps.` });
        }
    }

    let cost = 0;
    const updates: any = {};
    const now = new Date();
    let customSuccessMsg = "PowerUp Activated!";

    // --- LOGIC SWITCH ---
    switch (power_id) {
        
        // 1. FREEZE TEAM (Attack)
        case 'freezeTeam':
            cost = 125;
            if (!target_tid) return res.json({ status: "0", message: "Target required" });
            if (target_tid === tid) return res.json({ status: "0", message: "Cannot freeze yourself idiot!" });

            const targetFreezeRef = rtdb.ref(`teams/${target_tid}`);
            const targetFreezeSnap = await targetFreezeRef.once('value');
            if (!targetFreezeSnap.exists()) return res.json({ status: "0", message: "Target not found" });
            
            const tfData = targetFreezeSnap.val();
            
            // Check Immunity (Cannot be frozen for 15 mins after unfreeze)
            if (tfData.immune_until && new Date(tfData.immune_until) > now) {
                return res.json({ status: "0", message: "Target is immune to freezing!" });
            }
            
            // Check Invisibility (Cannot freeze invisible teams)
            if (tfData.invisible_until && new Date(tfData.invisible_until) > now) {
                return res.json({ status: "0", message: "Target is invisible (Ghost Protocol active)" });
            }

            // Apply Freeze (10 mins)
            await targetFreezeRef.update({
                freezed_on: now.toISOString(),
                frozen_by: tid, // Track attacker for Reverse Freeze
                freeze_duration_mins: 10
            });
            break;

        // 2. METER OFF (Attack)
        case 'meterOff':
            cost = 100;
            if (!target_tid) return res.json({ status: "0", message: "Target required" });
            if (target_tid === tid) return res.json({ status: "0", message: "Cannot stop your own meter idiot!" });


            // invivisbility check
            const targetMeterSnap = await rtdb.ref(`teams/${target_tid}`).once('value');
            const tmData = targetMeterSnap.val();
            if (tmData.invisible_until && new Date(tmData.invisible_until) > now) {
                return res.json({ status: "0", message: "Target is invisible (Ghost Protocol)!" });
            }
            
            // Apply Meter Jam (15 mins)
            const meterExpire = new Date(now.getTime() + 15 * 60000);
            await rtdb.ref(`teams/${target_tid}`).update({
                is_meter_off: true,
                meter_off_until: meterExpire.toISOString()
            });
            break;

        // 3. INVISIBILITY (Buff Self)
        case 'invisible':
            cost = 130;
            // Apply Invisibility (10 mins)
            const invisExpire = new Date(now.getTime() + 10 * 60000);
            updates['invisible_until'] = invisExpire.toISOString();
            break;

        // 4. SKIP LOCATION (Buff Self)
        case 'guessLocation':
            cost = 275;
            
            if (myData.skip_used === true) {
                return res.json({ status: "0", message: "You already used your 1 Skip!" });
            }

            const settingsSnap = await rtdb.ref('last_clue').once('value');
            const lastClue = settingsSnap.exists() ? Number(settingsSnap.val()) : 12; 
            if ((myData.current_clue_no || 1) >= (lastClue - 1)) {
                return res.json({ status: "0", message: "Cannot skip past level 11." });
            }

            // Execute Skip
            const nextClue = (myData.current_clue_no || 1) + 1;
            const randomRoute = Math.floor(Math.random() * 2) + 1;
            
            updates['current_clue_no'] = nextClue;
            updates['cid'] = `${nextClue}${randomRoute}`;
            updates['route'] = randomRoute;
            updates['skip_used'] = true;
            updates['prev_clue_solved_timestamp'] = now.toISOString();
            updates['hint_1'] = "-999";
            updates['hint_2'] = "-999";
            break;

        // 5. REVERSE FREEZE (Reaction)
        case 'reverseFreezeTeam':
            cost = 175;
            
            // Must be currently frozen
            if (!myData.freezed_on) {
                return res.json({ status: "0", message: "You are not frozen!" });
            }

            // Check 60s Window
            const frozenTime = new Date(myData.freezed_on);
            const diffSeconds = (now.getTime() - frozenTime.getTime()) / 1000;
            if (diffSeconds > 60) {
                return res.json({ status: "0", message: "Too late! Must use within 60s." });
            }

            const attackerId = myData.frozen_by;
            if (!attackerId) return res.json({ status: "0", message: "Attacker unknown." });

            // 1. Unfreeze Self
            updates['freezed_on'] = null; 
            updates['frozen_by'] = null;
            // Add immunity for 15 mins
            const immuneExpire = new Date(now.getTime() + 15 * 60000);
            updates['immune_until'] = immuneExpire.toISOString();

            const attackerSnap = await rtdb.ref(`teams/${attackerId}`).once('value');
            if (attackerSnap.exists()) {
                const attackerData = attackerSnap.val();
                
                if (attackerData.invisible_until && new Date(attackerData.invisible_until) > now) {
                    customSuccessMsg = "Unfrozen! But Attacker was Invisible & dodged the freeze.";
                } else {
                    // Attacker is vulnerable -> FREEZE THEM
                    await rtdb.ref(`teams/${attackerId}`).update({ 
                        freezed_on: now.toISOString(), 
                        freeze_duration_mins: 10, 
                        frozen_by: "REVERSED" 
                    });
                    customSuccessMsg = "REVERSED! You are free & Attacker is frozen.";
                }
            }
            break;

        default:
            return res.status(400).json({ status: "0", message: "Invalid PowerUp ID" });
    }

    // --- CHECK BALANCE & EXECUTE ---
    if (myBalance < cost) {
        return res.json({ status: "0", message: `Insufficient Funds. Need ${cost} PTS.` });
    }

    // Deduct Balance & Apply Self Updates
    updates['balance'] = myBalance - cost;
    await myTeamRef.update(updates);

    res.json({ 
        status: "1", 
        message: "PowerUp Activated!", 
        deducted: cost 
    });

  } catch (error) {
    console.error("PowerUp Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const getCluesWithPassword = async (req: Request, res: Response) => {
  try {
    const { password } = req.body;

    if (!password) {
      return res.status(400).json({
        status: "0",
        message: "Password required",
      });
    }

    // 1️⃣ Verify password from Firestore
    const credsRef = db.collection("admin_access").doc("monitoring_creds");
    const credsDoc = await credsRef.get();

    if (!credsDoc.exists) {
      return res.status(500).json({
        status: "0",
        message: "System config missing",
      });
    }

    const storedPassword = credsDoc.data()?.clue_password;

    if (!storedPassword) {
      return res.status(500).json({
        status: "0",
        message: "Clue password not configured",
      });
    }

    if (password !== storedPassword) {
      return res.status(401).json({
        status: "0",
        message: "Invalid password",
      });
    }

    // 2️⃣ Fetch clues
    const cluesSnapshot = await db.collection("clues").get();

    const clues: any[] = [];

    cluesSnapshot.forEach((doc) => {
      const data = doc.data();

      clues.push({
        id: doc.id,
        cid: data.cid,
        clue: data.clue,
        clue_type: data.clue_type || "text",
        hint1: data.hint1 ?? "",
        hint1_type: data.hint1_type || "text",
        hint2: data.hint2 ?? "",
        hint2_type: data.hint2_type || "text",
        location: data.location || null,
        updated_at: data.updated_at || null,
      });
    });

    return res.json({
      status: "1",
      message: "Clues fetched",
      clues,
    });

  } catch (error) {
    console.error("Get Clues Error:", error);
    return res.status(500).json({
      status: "0",
      message: "Server error",
    });
  }
};

// HELPERS
const isTeamFrozen = (teamData: any): { isFrozen: boolean; remaining: number } => {
  if (teamData.freezed_on) {
    const freezeTime = new Date(teamData.freezed_on);
    const duration = teamData.freeze_duration_mins || 10; // Default 10 mins
    const unfreezeTime = new Date(freezeTime.getTime() + duration * 60000);
    const now = new Date();

    if (now < unfreezeTime) {
      const remaining = Math.ceil((unfreezeTime.getTime() - now.getTime()) / 1000);
      return { isFrozen: true, remaining };
    }
  }
  return { isFrozen: false, remaining: 0 };
};

const sanitizeTeamState = async (teamRef: any, teamData: any) => {
  const updates: any = {};
  const now = new Date();
  let hasChanges = false;

  // 1. Check FREEZE Expiry
  if (teamData.freezed_on) {
    const freezeTime = new Date(teamData.freezed_on);
    const duration = teamData.freeze_duration_mins || 10;
    const unfreezeTime = new Date(freezeTime.getTime() + duration * 60000);
    
    if (now > unfreezeTime) {
      updates['freezed_on'] = null;
      updates['frozen_by'] = null;
      updates['freeze_duration_mins'] = null;
      hasChanges = true;
    }
  }

  // 2. Check INVISIBILITY Expiry
  if (teamData.invisible_until) {
    if (now > new Date(teamData.invisible_until)) {
      updates['invisible_until'] = null;
      hasChanges = true;
    }
  }

  // 3. Check IMMUNITY Expiry
  if (teamData.immune_until) {
    if (now > new Date(teamData.immune_until)) {
      updates['immune_until'] = null;
      hasChanges = true;
    }
  }

  // 4. Check METER JAM Expiry
  if (teamData.meter_off_until) {
    if (now > new Date(teamData.meter_off_until)) {
      updates['is_meter_off'] = false;
      updates['meter_off_until'] = null;
      hasChanges = true;
    }
  }

  // Apply updates if needed
  if (hasChanges) {
    await teamRef.update(updates);
    return { ...teamData, ...updates }; // Return clean data
  }
  
  return teamData; // Return original if no changes
};