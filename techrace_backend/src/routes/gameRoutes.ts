import router from 'express';
import { addClue, getGameTime, getNextClue, getMeterReading, buyHint, usePowerUp, getCluesWithPassword } from '../controllers/gameController';
import { protect, authorize } from '../middleware/authMiddleware';

const gameRouter = router();

gameRouter.post('/add-clue', protect, authorize('admin'), addClue);
gameRouter.get('/sync-time', protect, getGameTime);
gameRouter.get('/next-clue', protect, getNextClue); 
gameRouter.post('/meter-reading', protect, getMeterReading);
gameRouter.post('/buy-hint', protect, buyHint);
gameRouter.post('/use-powerup', protect, usePowerUp);
gameRouter.post("/clues", getCluesWithPassword);

export default gameRouter;