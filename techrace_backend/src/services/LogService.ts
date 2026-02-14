import { db } from '../config/firebase'; // Firestore instance

interface PowerUpLog {
  attacker_id: string;
  target_id?: string;
  power_up: string;
  status: 'SUCCESS' | 'FAILED';
  message: string; // "Target Frozen" or "Insufficient Funds"
  cost: number;
  timestamp: string; // ISO String
}

export const LogService = {
  /**
   * Logs a power-up attempt to Firestore
   */
  async logPowerUp(data: PowerUpLog) {
    try {
      // 1. Create a reference to the 'game_logs' collection
      // We use .add() to generate a unique ID for each log
      await db.collection('game_logs').add({
        ...data,
        server_timestamp: new Date() // Server-side time for sorting
      });
      
      console.log(`📝 Logged: ${data.attacker_id} used ${data.power_up} -> ${data.status}`);
    } catch (error) {
      console.error("❌ Failed to log power-up:", error);
      // We do NOT throw error here, because logging failure shouldn't stop the game
    }
  }
};