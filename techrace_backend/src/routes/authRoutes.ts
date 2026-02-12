import { Router } from 'express';
import { loginTeam, logoutTeam } from '../controllers/authController';
import { protect } from '../middleware/authMiddleware';

const router = Router();

router.post('/login', loginTeam);
router.post('/logout', protect, logoutTeam);

export default router;