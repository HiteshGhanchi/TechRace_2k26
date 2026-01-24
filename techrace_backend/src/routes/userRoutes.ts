import router from 'express';
import { newUser } from '../controllers/userController';
import { protect, authorize } from '../middleware/authMiddleware';

const userRouter = router();

userRouter.post('/add-user', protect, authorize('admin'), newUser);

export default userRouter;