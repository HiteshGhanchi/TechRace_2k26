import { rtdb } from '../config/firebase';
import { LogService } from './LogService';

export const PowerUpService = {
  
  /**
   * 1. FREEZE TEAM
   * Rules: Playing State Only, Card > Money, Target not Immune/Invisible/Frozen.
   */
  async freezeTeam(attackerId: string, targetId: string, currentBalance: number, attackerData: any): Promise<any> {
    let COST = 125;
    const POWER_ID = 'freezeTeam';
    const now = new Date();

    // 1. State Check (Attacker)
    if (attackerData.state !== 'Playing') return { success: false, message: "You are not in Playing state!" };

    // 2. Card Check
    let usedCard = false;
    if (attackerData.has_freeze_card === true) {
        COST = 0;
        usedCard = true;
    }

    // 3. Balance Check
    if (!usedCard && currentBalance < COST) {
        return { success: false, message: `Need ${COST} pts or a Freeze Card.` };
    }

    // 4. Target Validation
    if (!targetId || attackerId === targetId) return { success: false, message: "Invalid Target." };

    const targetRef = rtdb.ref(`teams/${targetId}`);
    const snap = await targetRef.once('value');
    if (!snap.exists()) return { success: false, message: "Target not found." };
    
    const target = snap.val();

    // 5. Target State & Status Checks
    if (target.state !== 'Playing') return { success: false, message: "Target is not in Playing state!" };
    
    if (target.is_immune && new Date(target.immune_until) > now) {
       return { success: false, message: "Target is Immune (Shield Active)!" };
    }
    if (target.is_invisible && new Date(target.invisible_until) > now) {
       return { success: false, message: "Target is Invisible (Ghost Mode)!" };
    }
    if (target.is_frozen && new Date(target.frozen_until) > now) {
       return { success: false, message: "Target is already Frozen!" };
    }

    // --- EXECUTE ---
    const updates: any = {};
    
    // Deduct
    if (usedCard) {
        updates['has_freeze_card'] = false;
    } else {
        updates['balance'] = currentBalance - COST;
    }
    await rtdb.ref(`teams/${attackerId}`).update(updates);

    // Apply Freeze
    const expiry = new Date(now.getTime() + 10 * 60000); // +10 Mins
    await targetRef.update({
      is_frozen: true,
      frozen_until: expiry.toISOString(),
      frozen_at: now.toISOString(), // Required for Reverse Freeze Timer
      frozen_by: attackerId
    });

    LogService.logPowerUp({
        attacker_id: attackerId, target_id: targetId, power_up: POWER_ID,
        status: 'SUCCESS', message: usedCard ? 'Frozen (Card Used)' : 'Frozen (Points Used)', 
        cost: COST, timestamp: now.toISOString()
    });

    return { success: true, message: "Target Frozen Successfully!", cost: COST };
  },

  /**
   * 2. METER JAM
   * Rules: Playing State, Card > Money, Target not Invisible/Already Jammed.
   */
  async meterOff(attackerId: string, targetId: string, currentBalance: number, attackerData: any): Promise<any> {
    let COST = 100;
    const POWER_ID = 'meterOff';
    const now = new Date();

    if (attackerData.state !== 'Playing') return { success: false, message: "You are not in Playing state!" };

    let usedCard = false;
    if (attackerData.has_meter_jam_card === true) {
        COST = 0;
        usedCard = true;
    }

    if (!usedCard && currentBalance < COST) return { success: false, message: `Need ${COST} pts or a Jam Card.` };
    if (!targetId || attackerId === targetId) return { success: false, message: "Invalid Target." };

    const targetRef = rtdb.ref(`teams/${targetId}`);
    const snap = await targetRef.once('value');
    if (!snap.exists()) return { success: false, message: "Target not found." };
    const target = snap.val();

    if (target.state !== 'Playing') return { success: false, message: "Target is not in Playing state!" };

    if (target.is_invisible && new Date(target.invisible_until) > now) {
      return { success: false, message: "Target is Invisible!" };
    }
    // Check if already jammed
    if (!target.is_meter_active && target.meter_jammed_until && new Date(target.meter_jammed_until) > now) {
        return { success: false, message: "Target meter is already jammed!" };
    }

    // --- EXECUTE ---
    const updates: any = {};
    if (usedCard) {
        updates['has_meter_jam_card'] = false;
    } else {
        updates['balance'] = currentBalance - COST;
    }
    await rtdb.ref(`teams/${attackerId}`).update(updates);

    const expiry = new Date(now.getTime() + 15 * 60000); // +15 Mins
    await targetRef.update({
      is_meter_active: false, // Set Flag False
      meter_jammed_until: expiry.toISOString(),
      meter_jammed_by: attackerId
    });

    LogService.logPowerUp({
        attacker_id: attackerId, target_id: targetId, power_up: POWER_ID,
        status: 'SUCCESS', message: 'Meter Jammed', cost: COST, timestamp: now.toISOString()
    });

    return { success: true, message: "Target Meter Jammed!", cost: COST };
  },

  /**
   * 3. INVISIBILITY
   * Rules: Playing State, Card > Money. 
   * Note: Persists existing Freeze/Jam status (does not cure them).
   */
  async invisible(attackerId: string, currentBalance: number, attackerData: any): Promise<any> {
    let COST = 130;
    const POWER_ID = 'invisible';
    const now = new Date();

    if (attackerData.state !== 'Playing') return { success: false, message: "You are not in Playing state!" };

    let usedCard = false;
    if (attackerData.has_invisibility_card === true) {
        COST = 0;
        usedCard = true;
    }

    if (!usedCard && currentBalance < COST) return { success: false, message: `Need ${COST} pts.` };

    // Check if already invisible
    if (attackerData.is_invisible && new Date(attackerData.invisible_until) > now) {
        return { success: false, message: "You are already Invisible!" };
    }

    // --- EXECUTE ---
    const updates: any = {};
    if (usedCard) {
        updates['has_invisibility_card'] = false;
    } else {
        updates['balance'] = currentBalance - COST;
    }

    const expiry = new Date(now.getTime() + 10 * 60000); // +10 Mins
    updates['is_invisible'] = true;
    updates['invisible_until'] = expiry.toISOString();
    
    // NOTE: We do NOT set is_frozen to false. Negative effects persist.

    await rtdb.ref(`teams/${attackerId}`).update(updates);

    LogService.logPowerUp({
        attacker_id: attackerId, power_up: POWER_ID,
        status: 'SUCCESS', message: 'Invisibility Active', cost: COST, timestamp: now.toISOString()
    });

    return { success: true, message: "Ghost Protocol Activated!", cost: COST };
  },

  /**
   * 4. SKIP LOCATION
   * Rules: Playing State, Max 1 per game. Cannot skip if at Clue 11 or 12 (assuming 12 total).
   */
  async guessLocation(attackerId: string, currentBalance: number, currentData: any): Promise<any> {
    let COST = 275;
    const POWER_ID = 'guessLocation';
    const now = new Date();

    if (currentData.state !== 'Playing') return { success: false, message: "You are not in Playing state!" };

    let usedCard = false;
    if (currentData.has_skip_card === true) {
        COST = 0;
        usedCard = true;
    }

    if (!usedCard && currentBalance < COST) return { success: false, message: `Need ${COST} pts.` };
    
    if (currentData.has_skipped_clue) return { success: false, message: "Already used Skip once!" };

    // Fetch Last Clue Config
    const settingsSnap = await rtdb.ref('last_clue').once('value');
    const lastClue = settingsSnap.exists() ? Number(settingsSnap.val()) : 12;
    const currentClue = currentData.current_clue_no || 1;

    // Rule: Cannot be used for last 2 locations.
    // If Total = 12. Cannot use at 11 (Skip to 12). Cannot use at 12 (Skip to Win).
    // So allowed Max = 10.
    if (currentClue >= (lastClue - 1)) {
        return { success: false, message: "Cannot skip the final levels (Last 2 Clues)." };
    }

    // --- EXECUTE ---
    const nextClue = currentClue + 1;
    const randomRoute = Math.floor(Math.random() * 2) + 1;

    const updates: any = {};
    if (usedCard) {
        updates['has_skip_card'] = false;
    } else {
        updates['balance'] = currentBalance - COST;
    }

    updates['has_skipped_clue'] = true;
    updates['current_clue_no'] = nextClue;
    updates['cid'] = `${nextClue}${randomRoute}`;
    updates['route'] = randomRoute;
    updates['prev_clue_solved_at'] = now.toISOString();
    updates['hint_1'] = "-999";
    updates['hint_2'] = "-999";

    await rtdb.ref(`teams/${attackerId}`).update(updates);

    LogService.logPowerUp({
        attacker_id: attackerId, power_up: POWER_ID,
        status: 'SUCCESS', message: 'Location Skipped', cost: COST, timestamp: now.toISOString()
    });

    return { success: true, message: "Location Skipped!", cost: COST };
  },

  /**
   * 5. REVERSE FREEZE
   * Rules: Playing State. Must be Frozen. Must be within 60s of Freeze.
   * Effect: Unfreeze Self + Shield. Freeze Attacker (even if they have shield/invisible - usually reverses pierce, but here we just freeze back).
   * Chaining: Allows Ping-Pong freezing.
   */
  async reverseFreeze(victimId: string, currentBalance: number, victimData: any): Promise<any> {
    const COST = 175;
    const POWER_ID = 'reverseFreezeTeam';
    const now = new Date();

    if (victimData.state !== 'Playing') return { success: false, message: "You are not in Playing state!" };

    if (currentBalance < COST) return { success: false, message: `Need ${COST} pts.` };

    // 1. Verify Frozen Status
    if (!victimData.is_frozen || !victimData.frozen_until) {
      return { success: false, message: "You are not frozen!" };
    }
    
    // 2. Verify 60s Timer using 'frozen_at'
    const frozenAt = new Date(victimData.frozen_at || victimData.frozen_until); 
    const diffSeconds = (now.getTime() - frozenAt.getTime()) / 1000;
    
    if (diffSeconds > 60) {
        return { success: false, message: "Too late! Must use within 60s." };
    }

    // 3. Identify Attacker
    const originalAttackerId = victimData.frozen_by;
    if (!originalAttackerId) return { success: false, message: "Attacker unknown." };

    // 4. Verify Original Attacker State (Must be Playing)
    const attackerRef = rtdb.ref(`teams/${originalAttackerId}`);
    const attackerSnap = await attackerRef.once('value');
    if (!attackerSnap.exists()) return { success: false, message: "Attacker left the game." };
    const attackerData = attackerSnap.val();

    if (attackerData.state !== 'Playing') return { success: false, message: "Attacker is not playing." };

    // --- EXECUTE ---
    // Update Self (Victim)
    const updatesSelf: any = {
        balance: currentBalance - COST,
        is_frozen: false,
        frozen_until: "",
        frozen_by: "",
        frozen_at: "",
        is_immune: true, // Grants Shield
        immune_until: new Date(now.getTime() + 15 * 60000).toISOString()
    };
    await rtdb.ref(`teams/${victimId}`).update(updatesSelf);

    // Update Original Attacker (Now Frozen)
    const attackerExpiry = new Date(now.getTime() + 10 * 60000);
    const updatesAttacker: any = {
        is_frozen: true,
        frozen_until: attackerExpiry.toISOString(),
        frozen_at: now.toISOString(), // Enables them to Reverse Freeze back
        frozen_by: victimId // Sets ME as the attacker, so they can revenge me
    };
    await attackerRef.update(updatesAttacker);

    LogService.logPowerUp({
        attacker_id: victimId, target_id: originalAttackerId, power_up: POWER_ID,
        status: 'SUCCESS', message: 'Reverse Freeze Executed', cost: COST, timestamp: now.toISOString()
    });

    return { success: true, message: "REVERSED! You are free & Attacker is frozen.", cost: COST };
  }
};