import { Router } from 'express';
import { adminDashboardLogin, adminLogin, checkInTeam, startGame, validateTeam } from '../controllers/adminController';
import { protect, authorize } from '../middleware/authMiddleware';

const router = Router();

router.post('/login', adminLogin);
router.post('/login/das', adminDashboardLogin);
router.post('/check-in', protect, authorize('admin', 'volunteer'), checkInTeam);
router.post('/start-game', protect, authorize('admin'), startGame);
router.post('/validate-team', protect, authorize('admin', 'volunteer'), validateTeam);

export default router;