import { Router } from 'express';
import { adminLogin, checkInTeam } from '../controllers/adminController';
import { protect, authorize } from '../middleware/authMiddleware';

const router = Router();

router.post('/login', adminLogin);
router.post('/check-in', protect, authorize('admin', 'volunteer'), checkInTeam);

export default router;