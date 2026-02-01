import { Router, Response, NextFunction } from 'express';
import { body, param, validationResult } from 'express-validator';
import * as alarmService from '../services/alarmService';
import * as snoozeService from '../services/snoozeService';
import { authenticate, AuthRequest } from '../middleware/auth';
import { AppError } from '../middleware/errorHandler';

const router = Router();

const validateRequest = (req: AuthRequest, res: Response, next: NextFunction) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    res.status(400).json({ errors: errors.array() });
    return;
  }
  next();
};

router.use(authenticate);

router.post(
  '/',
  [
    body('alarm_time').matches(/^([01]\d|2[0-3]):([0-5]\d)$/).withMessage('Invalid time format (HH:MM)'),
    body('penalty_amount').optional().isFloat({ min: 0.5, max: 100 }),
    body('destination_type').isIn(['charity', 'friend', 'penalty_pot']),
    body('destination_id').notEmpty(),
    body('days_of_week').optional().isArray(),
  ],
  validateRequest,
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const alarm = await alarmService.createAlarm(req.user.userId, req.body);
      res.status(201).json(alarm);
    } catch (error) {
      next(error);
    }
  }
);

router.get('/', async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }
    const alarms = await alarmService.getAlarms(req.user.userId);
    res.json(alarms);
  } catch (error) {
    next(error);
  }
});

router.get(
  '/:id',
  [param('id').isUUID()],
  validateRequest,
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const alarm = await alarmService.getAlarmById(req.user.userId, req.params.id);
      if (!alarm) {
        throw new AppError('Alarm not found', 404);
      }
      res.json(alarm);
    } catch (error) {
      next(error);
    }
  }
);

router.put(
  '/:id',
  [
    param('id').isUUID(),
    body('alarm_time').optional().matches(/^([01]\d|2[0-3]):([0-5]\d)$/),
    body('penalty_amount').optional().isFloat({ min: 0.5, max: 100 }),
    body('destination_type').optional().isIn(['charity', 'friend', 'penalty_pot']),
    body('destination_id').optional().notEmpty(),
    body('active').optional().isBoolean(),
    body('days_of_week').optional().isArray(),
  ],
  validateRequest,
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const alarm = await alarmService.updateAlarm(
        req.user.userId,
        req.params.id,
        req.body
      );
      res.json(alarm);
    } catch (error) {
      next(error);
    }
  }
);

router.delete(
  '/:id',
  [param('id').isUUID()],
  validateRequest,
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      await alarmService.deleteAlarm(req.user.userId, req.params.id);
      res.status(204).send();
    } catch (error) {
      next(error);
    }
  }
);

router.post(
  '/:id/toggle',
  [param('id').isUUID()],
  validateRequest,
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const alarm = await alarmService.toggleAlarm(req.user.userId, req.params.id);
      res.json(alarm);
    } catch (error) {
      next(error);
    }
  }
);

router.post(
  '/:id/snooze',
  [
    param('id').isUUID(),
    body('duration').optional().isInt({ min: 1, max: 30 }),
  ],
  validateRequest,
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const result = await snoozeService.recordSnooze(
        req.user.userId,
        req.params.id,
        req.body.duration
      );
      res.json({
        message: `$${result.snooze.charge_amount.toFixed(2)} charged. Snooze recorded.`,
        snooze: result.snooze,
        transaction: result.transaction,
      });
    } catch (error) {
      next(error);
    }
  }
);

router.post(
  '/:id/wake-up',
  [param('id').isUUID()],
  validateRequest,
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const result = await snoozeService.recordWakeUp(req.user.userId, req.params.id);
      res.json({
        message: "You're awake! Great job!",
        streak: result.streak,
      });
    } catch (error) {
      next(error);
    }
  }
);

router.get(
  '/:id/history',
  [param('id').isUUID()],
  validateRequest,
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const limit = parseInt(req.query.limit as string) || 50;
      const offset = parseInt(req.query.offset as string) || 0;
      const history = await snoozeService.getSnoozeHistory(
        req.user.userId,
        req.params.id,
        limit,
        offset
      );
      res.json(history);
    } catch (error) {
      next(error);
    }
  }
);

export default router;
