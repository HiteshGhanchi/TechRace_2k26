import { Request, Response } from 'express';
import { db, rtdb } from '../config/firebase';

/**
 * SAMPLE JSON PAYLOAD FOR POST /api/admin/add-user
 * {
 * "tid": "T-01",
 * "password": "password123",
 * "team_name": "Code Crushers", 
 * "email": "crushers@gmail.com", 
 * "name1": "Hitesh",
 * "name2": "",             <-- Can be empty for solo players
 * "phone": "9876543210"
 * }
 */

// --- HELPER 1: Add Static Data to Firestore (Auth) ---
const addNewUserFirestore = async (tid: string, data: any) => {
  try {
    const docRef = db.collection('teams').doc(tid);
    
    // 1. Check if Team ID already exists
    const doc = await docRef.get();
    if (doc.exists) {
      console.log(`Team ${tid} already exists in Firestore.`);
      return -999; 
    }

    // 2. Create the document
    await docRef.set({
      team_name: data.team_name, 
      email: data.email,        
      name1: data.name1,
      // FIX: Default to empty string if name2 is missing/null
      name2: data.name2 || "",  
      password: data.password,
      phone: data.phone || "",
      is_logged_in: false,      
      created_at: new Date().toISOString()
    });

    return 1; // Success
  } catch (error) {
    console.error("Firestore Creation Error:", error);
    return -999;
  }
};

// --- HELPER 2: Add Game State to Realtime DB (Game Logic) ---
const addTeamRT = async (tid: string, data: any) => {
  try {
    const ref = rtdb.ref(`teams/${tid}`);

    // FIX: Smartly format the members string
    let membersDisplay = data.name1;
    if (data.name2 && data.name2.trim() !== "") {
      membersDisplay = `${data.name1} & ${data.name2}`;
    }

    // Set Initial Game State
    await ref.set({
      // 1. Identification
      name: data.team_name,  
      members: membersDisplay, // Will be "Hitesh" OR "Hitesh & Rahul"
      
      // 2. Game Progress
      balance: 50,            
      current_clue_no: 1,    
      state: "WaitingForReg", 
      
      // 3. Routing & Logic
      cid: "0",              
      route: 0,              
      
      // 4. Power-ups & Status Effects
      is_frozen: false,
      frozen_until: "",      // Empty string or null means not active
      frozen_by: "",
      has_freeze_card: false,

      // Meter Jam (Attack)
      is_meter_off: false, 
      meter_jammed_until: "",
      meter_jammed_by: "",
      has_meter_jam_card: false,

      // Invisibility (Buff)
      is_invisible: false,
      invisible_until: "",
      has_invisibility_card: false,

      // Immunity (Shield)
      is_immune: false,
      immune_until: "",
      has_immunity_card: false,

      // Skip (Buff)
      has_skipped_clue: false,
      has_skip_card: false,       
      
      // 5. Hints
      hint_1: "-999",        
      hint_2: "-999",

      // 6. Security / Anti-Cheat
      last_lat: -999,
      last_lng: -999,
      
      registered_at: new Date().toISOString()
    });
    
  } catch (error) {
    console.error("RTDB Creation Error:", error);
    throw error; 
  }
};

// --- MAIN CONTROLLER ---
export const newUser = async (req: Request, res: Response) => {
  try {
    const { tid, ...data } = req.body;

    // Validation
    // Removed !data.name2 check to allow solo players
    if (!tid || !data.password || !data.name1 || !data.team_name || !data.email) {
      return res.status(400).json({ status: "0", message: "Missing required fields (tid, password, team_name, email, name1)" });
    }

    // 1. Add to Firestore (Auth & Profile)
    const status = await addNewUserFirestore(tid, data);
    if (status === -999) {
      return res.status(409).json({ status: "0", message: "Team ID already exists or Database Error" });
    }

    // 2. Add to Realtime Database (Game State)
    await addTeamRT(tid, data);

    res.status(201).json({ 
      status: "1", 
      message: "User added successfully to System", 
      t_id: tid 
    });

  } catch (error: any) {
    console.error("Error in newUser:", error);
    res.status(500).json({ 
      status: "0", 
      message: "Internal server error", 
      error: error.message 
    });
  }
};