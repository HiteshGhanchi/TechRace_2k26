import router from 'express';
import { addClue } from '../controllers/gameController';
import { protect, authorize } from '../middleware/authMiddleware';

const gameRouter = router();

gameRouter.post('/add-clue', protect, authorize('admin'), addClue);


export default gameRouter;