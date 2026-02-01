import { Router } from 'express';
import authRoutes from './auth';
import alarmRoutes from './alarms';
import userRoutes from './user';
import transactionRoutes from './transactions';
import charityRoutes from './charities';

const router = Router();

router.use('/auth', authRoutes);
router.use('/alarms', alarmRoutes);
router.use('/user', userRoutes);
router.use('/transactions', transactionRoutes);
router.use('/charities', charityRoutes);

export default router;
