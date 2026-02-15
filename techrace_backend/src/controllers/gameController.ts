import { Request, Response } from 'express';
import { db, rtdb } from '../config/firebase';
import { getDistance } from 'geolib';
import { PowerUpService } from '../services/PowerUpService';

// --- CLUE MANAGEMENT ---

export const addClue = async (req: Request, res: Response) => {
  try {
    const { cid, ...data } = req.body;
    if (!cid || !data.clue || data.lat === undefined || data.long === undefined) {
      return res.status(400).json({ status: "0", message: "Missing required fields" });
    }

    // 1. Firestore (Content)
    await db.collection('clues').doc(cid).set({
      cid,
      clue: data.clue,
      clue_type: data.clue_type || "text",
      hint1: data.hint1 || "",
      hint1_type: data.hint1_type || "text",
      hint2: data.hint2 || "",
      hint2_type: data.hint2_type || "text",
      location: { lat: data.lat, long: data.long },
      updated_at: new Date().toISOString()
    });

    // 2. Realtime DB (Coordinates for Meter)
    await rtdb.ref(`clues/${cid}`).set({ lat: data.lat, long: data.long });

    res.status(201).json({ status: "1", message: "Clue added successfully", clue_id: cid });
  } catch (error: any) {
    console.error("Add Clue Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

// --- GAME LOGIC ---

export const getGameTime = async (req: Request, res: Response) => {
  try {
    const snap = await rtdb.ref("start_datetime").once('value');
    if (!snap.exists()) return res.json({ status: "0", message: "Start time not configured" });

    let dbTimeStr = snap.val(); 
    if (!dbTimeStr.endsWith('Z') && !dbTimeStr.includes('+')) dbTimeStr = `${dbTimeStr}+05:30`;
    
    const targetDate = new Date(dbTimeStr); 
    const serverNow = new Date();          
    let remainingSeconds = Math.floor((targetDate.getTime() - serverNow.getTime()) / 1000);
    if (remainingSeconds < 0) remainingSeconds = 0;

    res.json({
      status: "1",
      data: {
        server_time_ist: serverNow.toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),   
        target_time_iso: dbTimeStr,     
        remaining_seconds: remainingSeconds 
      }
    });
  } catch (error) {
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const getNextClue = async (req: Request, res: Response) => {
  try {
    const tid = req.user.tid; 
    const teamRef = rtdb.ref(`teams/${tid}`);
    const teamSnap = await teamRef.once('value');
    if (!teamSnap.exists()) return res.status(404).json({ status: "0", message: "Team not found" });

    const teamData = teamSnap.val();
    const currentClueNo = teamData.current_clue_no || 1;

    // Victory Check
    const settingsSnap = await rtdb.ref('last_clue').once('value');
    const lastClue = settingsSnap.exists() ? Number(settingsSnap.val()) : 12;

    if (currentClueNo > lastClue) {
        return res.json({ 
            status: "2", 
            message: "VICTORY! You have completed the race.",
            final_balance: teamData.balance || 0
        });
    }

    const route = teamData.route || 1; 
    const targetCid = `${currentClueNo}${route}`;

    const clueDoc = await db.collection('clues').doc(targetCid).get();
    if (!clueDoc.exists) return res.status(404).json({ status: "0", message: "Clue content missing" });

    const clueData = clueDoc.data();
    
    // Check Hint Unlocks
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

    if (!curr_lat || !curr_lng) return res.status(400).json({ status: "0", message: "Location required" });

    const teamRef = rtdb.ref(`teams/${tid}`);
    const teamSnap = await teamRef.once('value');
    if (!teamSnap.exists()) return res.status(404).json({ status: "0", message: "Team not found" });
    let teamData = teamSnap.val();

    teamData = await cleanUpTeamState(teamRef, teamData);

    // Optimize DB Writes (Only if moved > 10m)
    const lastLat = teamData.last_lat || 0;
    const lastLng = teamData.last_lng || 0;
    const distMoved = getDistance({ latitude: lastLat, longitude: lastLng }, { latitude: curr_lat, longitude: curr_lng });

    if (distMoved > 10 || lastLat === 0 || lastLat === -999) {
        await teamRef.update({
          last_lat: curr_lat,
          last_lng: curr_lng,
          last_location_update: new Date().toISOString()
        });
    }

    // 1. Sabotage Check (Meter Jam)
    // New Logic: Check 'is_meter_active' flag directly
    if (teamData.is_meter_active === false) {
       // Optional: Double check time if you want server-side strictness
       if (new Date(teamData.meter_jammed_until) > new Date()) {
           return res.json({ status: "1", distance: 9999, message: "METER JAMMED", sabotage: true });
       }
    }

    // 2. Identify Target
    const currentClueNo = teamData.current_clue_no || 1;
    const route = teamData.route || 1;
    const targetCid = `${currentClueNo}${route}`;

    // 3. Fetch Coordinates
    const clueSnap = await rtdb.ref(`clues/${targetCid}`).once('value');
    if (!clueSnap.exists()) return res.json({ status: "1", distance: 0, message: "No active target" }); 

    const clueData = clueSnap.val();
    const distance = getDistance(
      { latitude: curr_lat, longitude: curr_lng },
      { latitude: clueData.lat, longitude: clueData.long }
    );

    res.json({ status: "1", distance: distance });

  } catch (error) {
    console.error("Meter Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const buyHint = async (req: Request, res: Response) => {
  try {
    const tid = req.user.tid;
    const { hint_no } = req.body; 

    if (!hint_no || (hint_no !== 1 && hint_no !== 2)) return res.status(400).json({ status: "0", message: "Invalid hint number" });

    const teamRef = rtdb.ref(`teams/${tid}`);
    const snap = await teamRef.once('value');
    if (!snap.exists()) return res.status(404).json({ status: "0", message: "Team not found" });
    const teamData = snap.val();

    // Freeze Check (NEW LOGIC)
    if (teamData.is_frozen && new Date(teamData.frozen_until) > new Date()) {
        return res.json({ status: "0", message: "System Frozen!" });
    }

    // Check if unlocked
    if (teamData[`hint_${hint_no}`] && teamData[`hint_${hint_no}`] !== "-999") {
      return res.json({ status: "0", message: "Hint already unlocked" });
    }

    // Lock Timer Logic
    const lastSolved = teamData.prev_clue_solved_at || new Date().toISOString(); // Fallback to now if missing
    const diffMinutes = (new Date().getTime() - new Date(lastSolved).getTime()) / 60000; 
    
    if (hint_no === 1 && diffMinutes < 5) return res.json({ status: "0", message: `Hint 1 locked. Wait ${Math.ceil(5 - diffMinutes)} mins.` });
    if (hint_no === 2 && diffMinutes < 10) return res.json({ status: "0", message: `Hint 2 locked. Wait ${Math.ceil(10 - diffMinutes)} mins.` });

    const cost = 100;
    if (teamData.balance < cost) return res.json({ status: "0", message: `Need ${cost} pts` });

    // Fetch Content
    const currentClueNo = teamData.current_clue_no || 1;
    const route = teamData.route || 1;
    const targetCid = `${currentClueNo}${route}`;
    const clueDoc = await db.collection('clues').doc(targetCid).get();
    const clueData = clueDoc.data();

    // Deduct & Unlock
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
    const tid = req.user.tid;
    const { power_id, target_tid } = req.body;

    const mySnap = await rtdb.ref(`teams/${tid}`).once('value');
    if (!mySnap.exists()) return res.status(404).json({ status: "0", message: "Team not found" });
    const myData = mySnap.val();
    const balance = myData.balance || 0;

    // const teamRef = rtdb.ref(`teams/${target_tid}`);
    // const teamSnap = await teamRef.once('value');
    // if (!teamSnap.exists()) return res.status(404).json({ status: "0", message: "Enemy Team not found" })
    // let teamData = teamSnap.val();
    // teamData = await cleanUpTeamState(teamRef, teamData);

    

    // Global Freeze Check
    if (myData.is_frozen && power_id !== 'reverseFreezeTeam') {
        if (new Date(myData.frozen_until) > new Date()) {
             return res.json({ status: "0", message: "You are Frozen!" });
        }
    }

    let result;
    // Updated: Pass `myData` to ALL functions
    switch (power_id) {
        case 'freezeTeam':
            result = await PowerUpService.freezeTeam(tid, target_tid, balance, myData);
            break;
        case 'meterOff':
            result = await PowerUpService.meterOff(tid, target_tid, balance, myData);
            break;
        case 'invisible':
            result = await PowerUpService.invisible(tid, balance, myData);
            break;
        case 'guessLocation':
            result = await PowerUpService.guessLocation(tid, balance, myData);
            break;
        case 'reverseFreezeTeam':
            result = await PowerUpService.reverseFreeze(tid, balance, myData);
            break;
        default:
            return res.status(400).json({ status: "0", message: "Invalid PowerUp ID" });
    }

    if (result.success) {
        return res.json({ status: "1", message: result.message, deducted: result.cost });
    } else {
        return res.json({ status: "0", message: result.message });
    }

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

const cleanUpTeamState = async (teamRef: any, data: any) => {
    const now = new Date();
    const updates: any = {};
    let hasUpdates = false;

    // 1. Clean Freeze
    if (data.is_frozen && data.frozen_until) {
        if (now > new Date(data.frozen_until)) {
            updates['is_frozen'] = false;
            updates['frozen_until'] = null; // or keep for history, up to you
            updates['frozen_by'] = null;
            hasUpdates = true;
        }
    }

    // 2. Clean Meter Jam (Note: logic is flipped, active = true is normal)
    if (data.is_meter_active === false && data.meter_jammed_until) {
        if (now > new Date(data.meter_jammed_until)) {
            updates['is_meter_active'] = true; // Restore meter
            updates['meter_jammed_until'] = null;
            hasUpdates = true;
        }
    }

    // 3. Clean Invisibility
    if (data.is_invisible && data.invisible_until) {
        if (now > new Date(data.invisible_until)) {
            updates['is_invisible'] = false;
            updates['invisible_until'] = null;
            hasUpdates = true;
        }
    }

    // 4. Clean Immunity
    if (data.is_immune && data.immune_until) {
        if (now > new Date(data.immune_until)) {
            updates['is_immune'] = false;
            updates['immune_until'] = null;
            hasUpdates = true;
        }
    }

    // Apply updates if needed
    if (hasUpdates) {
        await teamRef.update(updates);
        // Return the "Clean" data so the rest of the function uses fresh info
        return { ...data, ...updates }; 
    }

    return data; // No changes needed
};