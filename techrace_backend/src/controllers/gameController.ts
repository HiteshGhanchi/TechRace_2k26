import { Request, Response } from 'express';
import { db, rtdb } from '../config/firebase';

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

    // 1. Check if Clue ID already exists
    const doc = await docRef.get();
    if (doc.exists) {
      console.log(`Clue ${cid} already exists in Firestore. Overwriting...`);
    }

    // 2. Create/Update the document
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

// --- HELPER 2: Add Clue to Realtime DB (For Game State) ---
const addClueRT = async (cid: string, data: any) => {
  try {
    const ref = rtdb.ref(`clues/${cid}`);

    await ref.set({
      cid: cid,
      clue: data.clue,
      clue_type: data.clue_type || "text",
      
      hint1: data.hint1 || "",
      hint1_type: data.hint1_type || "text",
      
      hint2: data.hint2 || "",
      hint2_type: data.hint2_type || "text",
      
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

    // 1. Add to Firestore
    const status = await addClueFirestore(cid, data);
    if (status === -999) {
      return res.status(500).json({ status: "0", message: "Database Error (Firestore)" });
    }

    // 2. Add to Realtime Database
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