import { Request, Response } from 'express';
import { db, rtdb } from '../config/firebase';
import jwt from 'jsonwebtoken';
import { getDistance } from 'geolib'; 

interface TeamFirestore {
  password: string;
  name1: string;
  name2: string;
  is_logged_in: boolean;
}

interface TeamRealtime {
  state: string; 
  logout_loc_lat: number;
  logout_loc_lng: number;
  current_clue_no: number;
}

export const loginTeam = async (req: Request, res: Response) => {
  try {
    const { tid, password, curr_lat, curr_lng } = req.body;

    // --- STEP 1: VALIDATION ---
    if (!tid || !password) {
      return res.status(400).json({ status: "0", message: "Missing Credentials" });
    }

    // --- STEP 2: CHECK FIRESTORE (Credentials) ---
    const teamDocRef = db.collection('teams').doc(tid);
    const teamDoc = await teamDocRef.get();

    if (!teamDoc.exists) {
      return res.json({ status: "0", message: "Team ID not found" });
    }

    const teamData = teamDoc.data() as TeamFirestore;

    // Password Check
    if (teamData.password !== password) {
      return res.json({ status: "0", message: "Incorrect Password" });
    }

    // Single Device Check
    if (teamData.is_logged_in) {
      return res.json({ status: "0", message: "Already logged in on another device. Logout first." });
    }

    // --- STEP 3: CHECK REALTIME DB (Game State & Anti-Cheat) ---
    const rtdbRef = rtdb.ref(`teams/${tid}`);
    const rtdbSnap = await rtdbRef.once('value');
    
    // If team exists in Auth but not in Game, initialize them (Self-Healing)
    if (!rtdbSnap.exists()) {
       // You could call an initialization function here
       return res.json({ status: "0", message: "Team not initialized in Game DB" });
    }

    const gameData = rtdbSnap.val() as TeamRealtime;

    // Ban Check
    if (gameData.state === "Banned") {
      return res.json({ status: "0", message: "DISQUALIFIED: You have been banned." });
    }

    // Anti-Cheat: Distance Check (The "Superman" prevention)
    // If they logged out at College and log in 5 mins later at Marine Drive, that's impossible.

    console.log("Curr Location:", curr_lat, curr_lng);
    console.log("Last Logout Location:", gameData.logout_loc_lat, gameData.logout_loc_lng);
    if(gameData.state === "Playing"){
        if (gameData.logout_loc_lat && gameData.logout_loc_lat !== -999) {
        const distance = getDistance(
            { latitude: curr_lat, longitude: curr_lng },
            { latitude: gameData.logout_loc_lat, longitude: gameData.logout_loc_lng }
        );
        
        // Allow 250 meters of drift/travel
        if (distance > 250) {
            return res.json({ 
                status: "2", 
                message: `Suspicious Movement Detected (${distance}m jump). Login Denied.` 
            });
        }
        }
    }
    // --- STEP 4: SUCCESS ---
    
    // 1. Mark as Logged In
    await teamDocRef.update({ is_logged_in: true });

    // 2. Generate Token
    const token = jwt.sign({ tid: tid }, process.env.JWT_SECRET || 'secret', { expiresIn: '24h' });

    // 3. Return Data
    res.json({
      status: "1",
      message: "Connection Established",
      token: token,
      p1: teamData.name1,
      p2: teamData.name2,
      current_clue_no: gameData.current_clue_no
    });

  } catch (error) {
    console.error("Login Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

export const logoutTeam = async (req: Request, res: Response) => {
  try {
    const { tid, curr_lat, curr_lng } = req.body;

    if (!tid) {
      return res.status(400).json({ status: "0", message: "Team ID required" });
    }

    // 1. UPDATE FIRESTORE
    await db.collection('teams').doc(tid).update({ 
      is_logged_in: false 
    });

    // 2. UPDATE REALTIME DB (FIXED)
    // Check if variables are not undefined/null explicitly
    if (curr_lat !== undefined && curr_lng !== undefined) {
      await rtdb.ref(`teams/${tid}`).update({
        logout_loc_lat: curr_lat,
        logout_loc_lng: curr_lng
      });
    }

    res.json({ status: "1", message: "Logged out successfully" });

  } catch (error) {
    console.error("Logout Error:", error);
    res.status(500).json({ status: "0", message: "Server Error during logout" });
  }
};