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
// ✅ This handles the "Heavy" data (Text, URLs, Types)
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
// ✅ FIXED: Removed redundant text data. Now only stores coordinates.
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

    // 1. Fetch Team Progress
    const teamSnap = await rtdb.ref(`teams/${tid}`).once('value');
    if (!teamSnap.exists()) {
        return res.status(404).json({ status: "0", message: "Team not found" });
    }

    const teamData = teamSnap.val();
    
    // 2. Determine Target CID
    const currentClueNo = teamData.current_clue_no || 1;
    const route = teamData.route || 1; 
    const targetCid = `${currentClueNo}${route}`;

    // 3. Fetch Clue CONTENT from Firestore
    const clueDoc = await db.collection('clues').doc(targetCid).get();

    if (!clueDoc.exists) {
      return res.status(404).json({ status: "0", message: "Clue content missing in DB" });
    }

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

// --- 4. SECURE METER READING (The Polling API) ---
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

    const teamData = teamSnap.val();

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

    const teamData = snap.val();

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