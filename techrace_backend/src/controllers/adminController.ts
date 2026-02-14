import { Request, Response } from 'express';
import { rtdb, db } from '../config/firebase';
import jwt from 'jsonwebtoken';
import { getDistance } from 'geolib';

const generateNewPassword = () => {
  return Math.floor(100 + Math.random() * 900).toString(); // e.g., "452"
};

export const adminLogin = async (req: Request, res: Response) => {
  try {
    console.log("Admin Login Attempt:", req.body);
    const { cid, password } = req.body;

    // 1. Validate Input
    if (cid === undefined || !password) {
      return res.status(400).json({ status: "0", message: "Missing CID or Password" });
    }

    // 2. Fetch Credentials
    const credsRef = db.collection('admin_access').doc('credentials');
    const doc = await credsRef.get();

    if (!doc.exists) {
      // Create default if missing (Prevents crash if you forgot to make the DB entry)
      await credsRef.set({ "0": "admin123" });
      return res.status(500).json({ status: "0", message: "System Config Missing (Created Default)" });
    }

    const data = doc.data();
    
    // SAFETY FIX: Convert cid to string to match Firestore keys
    const cidStr = String(cid); 
    const storedPassword = data ? data[cidStr] : null;

    if (!storedPassword) {
      return res.status(401).json({ status: "0", message: "Invalid ID" });
    }

    if (storedPassword !== password) {
      return res.status(401).json({ status: "0", message: "Invalid Password" });
    }

    // 3. Password Rotation (Warning: This changes the password every time!)
    // If you are testing, you might want to COMMENT THIS OUT temporarily.
    const newPassword = generateNewPassword();
    await credsRef.update({
      [cidStr]: newPassword
    });

    console.log(`[Security] Password for ID ${cidStr} rotated: ${storedPassword} -> ${newPassword}`);

    const role = cidStr === "0" ? "admin" : "volunteer";
    
    const token = jwt.sign(
      { vid: cidStr, role: role }, 
      process.env.JWT_SECRET || 'secret', 
      { expiresIn: '12h' }
    );

    res.json({
      status: "1",
      message: "Access Granted",
      token: token,
      role: role
    });

  } catch (error) {
    console.error("Admin Login Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const adminDashboardLogin = async (req: Request, res: Response) => {
  try {
    console.log("Admin Login Attempt:", req.body);
    const { cid, password } = req.body;

    // 1. Validate Input
    if (cid === undefined || !password) {
      return res.status(400).json({ status: "0", message: "Missing CID or Password" });
    }

    // 2. Fetch Credentials
    const credsRef = db.collection('admin_access').doc('monitoring_creds');
    const doc = await credsRef.get();

    if (!doc.exists) {
      // Create default if missing (Prevents crash if you forgot to make the DB entry)
      await credsRef.set({ "admin": "admin123" });
      return res.status(500).json({ status: "0", message: "System Config Missing (Created Default)" });
    }

    const data = doc.data();
    
    // SAFETY FIX: Convert cid to string to match Firestore keys
    const cidStr = String(cid); 
    const storedPassword = data ? data[cidStr] : null;

    if (!storedPassword) {
      return res.status(401).json({ status: "0", message: "Invalid ID" });
    }

    if (storedPassword !== password) {
      return res.status(401).json({ status: "0", message: "Invalid Password" });
    }

    const role = "admin_dashboard";
    
    const token = jwt.sign(
      { vid: cidStr, role: role }, 
      process.env.JWT_SECRET || 'secret', 
      { expiresIn: '12h' }
    );

    res.json({
      status: "1",
      message: "Access Granted",
      token: token,
      role: role
    });

  } catch (error) {
    console.error("Admin Login Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
}

/**
  API: POST /api/admin/check-in
  DESK ADMIN SCANS QR OR TYPES TID
  Input: { "tid": "T-01" }
  Output: { "status": "1", "message": "Team T-01 Checked In!" }
 */
export const checkInTeam = async (req: Request, res: Response) => {
  try {
    const { tid } = req.body;

    if (!tid) {
      return res.status(400).json({ status: "0", message: "Team ID is required" });
    }

    // 1. Check if Team exists in Realtime DB
    const teamRef = rtdb.ref(`teams/${tid}`);
    const snapshot = await teamRef.once('value');

    if (!snapshot.exists()) {
      return res.status(404).json({ status: "0", message: "Team ID not found in Game DB" });
    }

    const teamData = snapshot.val();

    // 2. Check Current State (Idempotency)
    // If they are already active, don't overwrite/reset them
    if (teamData.state !== "WaitingForReg") {
      return res.json({ 
        status: "2", 
        message: `Team is already in state: ${teamData.state}. Check-in skipped.` 
      });
    }

    // 3. Update State to "WaitingForGameStart"
    // This effectively "Unlocks" the team to wait for the global start signal
    await teamRef.update({
      state: "WaitingForGameStart",
      checked_in_at: new Date().toISOString() // Useful for logs
    });
    

    res.json({ 
      status: "1", 
      message: `Success! Team ${teamData.name} is now Ready.`,
      team_name: teamData.name 
    });

  } catch (error) {
    console.error("Check-In Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const startGame = async (req: Request, res: Response) => {
  try {

    const routesSnap = await rtdb.ref('routes').once('value');
    const totalRoutes = (routesSnap.exists() && routesSnap.val() > 0) ? routesSnap.val() : 2;

    // 1. Get reference to ALL teams
    const teamsRef = rtdb.ref('teams');
    const snapshot = await teamsRef.once('value');

    if (!snapshot.exists()) {
      return res.status(404).json({ status: "0", message: "No teams found" });
    }

    const updates: any = {};
    const teams = snapshot.val();

    var gameStartTime = new Date().toISOString();

    // if is_game_started is true, then use the real_start_time from db
    const isGameStartedRef = rtdb.ref('is_game_started');
    const isGameStartedSnap = await isGameStartedRef.once('value');
    if (isGameStartedSnap.exists() && isGameStartedSnap.val() === true) {
      const realStartTimeSnap = await rtdb.ref('real_start_time').once('value');
      if (realStartTimeSnap.exists()) {
        gameStartTime = realStartTimeSnap.val();
      }
    }
    else {
      // if is_game_started is false, then set it to true and set the real_start_time to current time
      await isGameStartedRef.set(true);
      await rtdb.ref('real_start_time').set(gameStartTime);
    }

    // 2. Prepare Updates (Batch Operation)
    // We only update teams that are checked in
    let count = 0;
    Object.keys(teams).forEach((tid) => {
      // Only start teams that are ready
      if (teams[tid].state === "WaitingForGameStart") {
        const randomRoute = Math.floor(Math.random() * totalRoutes) + 1;
        updates[`${tid}/state`] = "Playing";
        updates[`${tid}/prev_clue_solved_timestamp`] = gameStartTime;
        updates[`${tid}/route`] = randomRoute;
        updates[`${tid}/cid`] = `1${randomRoute}`;
        count++;
      }
    });

    if (count === 0) {
      return res.json({ status: "1", message: "No ready teams to start." });
    }

    // 3. Commit Updates Atomically
    await teamsRef.update(updates);

    console.log(`✅ Game Started! ${count} teams activated.`);
    
    res.json({ 
      status: "1", 
      message: `GAME STARTED! ${count} teams are now Playing.` 
    });

  } catch (error) {
    console.error("Start Game Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const validateTeam = async (req: Request, res: Response) => {
  try {
    const { tid, lat, lng } = req.body; // Validator's GPS
    const validatorCid = req.user.vid;  // Validator's ID (e.g. "11") or "0"
    const role = req.user.role;         // "admin" or "volunteer"

    if (!tid || !lat || !lng) {
      return res.status(400).json({ status: "0", message: "Missing Validator Data" });
    }

    // 1. Fetch Team Status
    const teamRef = rtdb.ref(`teams/${tid}`);
    const teamSnap = await teamRef.once('value');
    if (!teamSnap.exists()) return res.status(404).json({ status: "0", message: "Team not found" });
    
    const teamData = teamSnap.val();

    // FREEZE CHECK
    if (teamData.freezed_on) {
        const freezeTime = new Date(teamData.freezed_on);
        const unfreezeTime = new Date(freezeTime.getTime() + 7.5 * 60000); // Add 7.5 mins
        const now = new Date();

        if (now < unfreezeTime) {
            const remaining = Math.ceil((unfreezeTime.getTime() - now.getTime()) / 1000);
            return res.json({ status: "0", message: `Team is Frozen for ${remaining}s` });
        }
    }
    
    // 2. Identify The Clue They Need
    const currentClueNo = teamData.current_clue_no || 1;
    const route = teamData.route || 1;
    const targetCid = `${currentClueNo}${route}`; // e.g., "11" or "12"

    // 3. Fetch Target Coordinates from Firestore
    const clueDoc = await db.collection('clues').doc(targetCid).get();
    if (!clueDoc.exists) {
        return res.status(500).json({ status: "0", message: "Clue Data Missing in DB" });
    }
    const clueData = clueDoc.data();
    if (!clueData?.location || clueData.location.lat === undefined || clueData.location.long === undefined) {
        return res.json({ status: "0", message: "Target Coordinates missing in Database" });
    }

    const targetLoc = clueData.location;
    
    const teamLat = Number(teamData.last_lat);
    const teamLng = Number(teamData.last_lng);
    const targetLat = Number(targetLoc.lat);
    const targetLng = Number(targetLoc.long);
    const validatorLat = Number(lat);
    const validatorLng = Number(lng);

    if (isNaN(teamLat) || isNaN(teamLng) || teamLat === 0) {
         return res.json({ status: "0", message: "Team GPS not valid. Ask them to check Meter." });
    }
    if (isNaN(targetLat) || isNaN(targetLng)) {
         return res.json({ status: "0", message: "Database Error: Invalid Target Coords" });
    } 

    const distTeamToTarget = getDistance(
        { latitude: teamData.last_lat, longitude: teamData.last_lng },
        { latitude: targetLoc.lat, longitude: targetLoc.long }
    );

    // Tolerance: 60 meters (Teams might be slightly drifting)
    if (distTeamToTarget > 60) {
        return res.json({ status: "0", message: `Team is too far (${distTeamToTarget}m).` });
    }

    // RULE 2: VALIDATOR VERIFICATION
    if (role !== 'admin') {
        // A. Volunteer ID Check
        // If I am Volunteer "11", I cannot validate a team looking for Clue "21"
        if (validatorCid !== targetCid) {
            return res.json({ status: "0", message: `Wrong Spot! You are Station ${validatorCid}, Team needs ${targetCid}.` });
        }

        // B. Volunteer Location Check
        // Validator must also be physically present
        const distValidatorToTarget = getDistance(
            { latitude: lat, longitude: lng },
            { latitude: targetLoc.lat, longitude: targetLoc.long }
        );

        if (distValidatorToTarget > 50) {
            return res.json({ status: "0", message: `You are not at the spot! (${distValidatorToTarget}m away).` });
        }
    }
    // Note: Admins bypass Rule 2 (ID check and Location check)

    // Calculate Score (Base 20 + Time Bonus)
    let pointsToAdd = 20;
    const lastSolved = teamData.prev_clue_solved_timestamp ? new Date(teamData.prev_clue_solved_timestamp) : new Date();
    const now = new Date();
    const minutesTaken = (now.getTime() - lastSolved.getTime()) / 60000;
    
    // Bonus: Starts at 60, drops 1 pt per minute. Min 0.
    let timeBonus = Math.max(0, 60 - Math.floor(minutesTaken)); 
    pointsToAdd += timeBonus;

    const newBalance = (teamData.balance || 0) + pointsToAdd;
    const nextClueNo = currentClueNo + 1;
    const lastClueSnap = await rtdb.ref('last_clue').once('value');
    const lastClue = lastClueSnap.exists() ? Number(lastClueSnap.val()) : 12;

    // Update Team in Realtime DB
    const updates: any = {
        balance: newBalance,
        current_clue_no: nextClueNo,
        prev_clue_solved_timestamp: now.toISOString(),
        hint_1: "-999",
        hint_2: "-999"
    };
    if (nextClueNo > lastClue) {
        updates.state = "Finished";
    }
    await teamRef.update(updates);

    res.json({ 
        status: "1", 
        message: "Team Validated!", 
        points: pointsToAdd,
        next_clue: nextClueNo 
    });

  } catch (error) {
    console.error("Validation Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};