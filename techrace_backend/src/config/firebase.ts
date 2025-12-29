import * as admin from 'firebase-admin';
import dotenv from 'dotenv';

dotenv.config();

// Initialize the app ONLY ONCE
if (!admin.apps.length) {
  try {
    admin.initializeApp({
      credential: admin.credential.cert({
        projectId: process.env.FIREBASE_PROJECT_ID,
        clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
        // Handle newline characters in private key (common issue with .env)
        privateKey: process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, '\n'),
      }),
      databaseURL: process.env.FIREBASE_DATABASE_URL, // Critical for Realtime DB
    });
    console.log("🔥 Firebase Admin Initialized");
  } catch (error) {
    console.error("❌ Firebase Init Error:", error);
  }
}

// Export the instances
export const db = admin.firestore(); // Cloud Firestore
export const rtdb = admin.database(); // Realtime Database