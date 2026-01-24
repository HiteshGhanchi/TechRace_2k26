import { Router } from 'express';
import { loginTeam, logoutTeam } from '../controllers/authController';

const router = Router();

router.post('/login', loginTeam);
router.post('/logout', logoutTeam);

export default router;