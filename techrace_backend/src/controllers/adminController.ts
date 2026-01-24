import { Request, Response } from 'express';
import { rtdb, db } from '../config/firebase';
import jwt from 'jsonwebtoken';

const generateNewPassword = () => {
  return Math.floor(100 + Math.random() * 900).toString(); // e.g., "452"
};

/**
  API: POST /api/admin/login
  Input: { "cid": "11", "password": "112" }
  Output: { "status": "1", "message": "Admin login.", "token": token, "role": "volunteer" }
 */

export const adminLogin = async (req: Request, res: Response) => {
  try {
    const { cid, password } = req.body; // cid can be "0" (Admin) or "11" (Volunteer)

    if (!cid || !password) {
      return res.status(400).json({ status: "0", message: "Missing CID or Password" });
    }

    // 1. Fetch the Credentials Document
    const credsRef = db.collection('admin_access').doc('credentials');
    const doc = await credsRef.get();

    if (!doc.exists) {
      return res.status(500).json({ status: "0", message: "System Config Missing (Credentials DB)" });
    }

    const data = doc.data();
    const storedPassword = data ? data[cid] : null;

    // 2. Validate User
    if (!storedPassword) {
      return res.status(401).json({ status: "0", message: "Invalid ID" });
    }

    if (storedPassword !== password) {
      return res.status(401).json({ status: "0", message: "Invalid Password" });
    }

    // 3. SECURITY: ROTATE PASSWORD IMMEDIATELY
    // The old password ("112") is destroyed. A new one ("884") is created.
    const newPassword = generateNewPassword();

    await credsRef.update({
      [cid]: newPassword
    });

    console.log(`[Security] Password for ID ${cid} rotated from ${storedPassword} to ${newPassword}`);

    // 4. Generate Token
    // We give role 'admin' if cid is "0", else 'volunteer'
    const role = cid === "0" ? "admin" : "volunteer";
    
    const token = jwt.sign(
      { vid: cid, role: role }, 
      process.env.JWT_SECRET || 'secret', 
      { expiresIn: '12h' }
    );

    // 5. Success Response
    res.json({
      status: "1",
      message: "Access Granted. Password has been rotated.",
      token: token,
      role: role,
      // Optional: You can send the new password back if the user needs to know it for next time
      // next_password: newPassword 
    });

  } catch (error) {
    console.error("Admin Login Error:", error);
    res.status(500).json({ status: "0", message: "Server Error" });
  }
};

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