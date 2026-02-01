import { Router, Response, NextFunction } from 'express';
import { body, validationResult } from 'express-validator';
import * as authService from '../services/authService';
import * as stripeService from '../services/stripeService';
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

router.get('/', async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }
    const user = await authService.getUserById(req.user.userId);
    if (!user) {
      throw new AppError('User not found', 404);
    }
    res.json(user);
  } catch (error) {
    next(error);
  }
});

router.put(
  '/',
  [
    body('email').optional().isEmail().normalizeEmail(),
    body('timezone').optional().isString(),
    body('monthly_limit').optional().isFloat({ min: 0 }),
  ],
  validateRequest,
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const user = await authService.updateUser(req.user.userId, req.body);
      res.json(user);
    } catch (error) {
      next(error);
    }
  }
);

router.get('/stats', async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }
    const stats = await snoozeService.getUserStats(req.user.userId);
    res.json(stats);
  } catch (error) {
    next(error);
  }
});

router.post(
  '/payment-method/setup',
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const customerId = await stripeService.getOrCreateCustomer(
        req.user.userId,
        req.user.email
      );
      const clientSecret = await stripeService.createSetupIntent(customerId);
      res.json({ clientSecret });
    } catch (error) {
      next(error);
    }
  }
);

router.get(
  '/payment-methods',
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const user = await authService.getUserById(req.user.userId);
      if (!user?.stripe_customer_id) {
        res.json([]);
        return;
      }
      const paymentMethods = await stripeService.getPaymentMethods(
        user.stripe_customer_id
      );
      res.json(paymentMethods);
    } catch (error) {
      next(error);
    }
  }
);

router.post(
  '/payment-methods/:id/default',
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      const user = await authService.getUserById(req.user.userId);
      if (!user?.stripe_customer_id) {
        throw new AppError('No payment methods on file', 400);
      }
      await stripeService.setDefaultPaymentMethod(
        user.stripe_customer_id,
        req.params.id
      );
      res.json({ message: 'Default payment method updated' });
    } catch (error) {
      next(error);
    }
  }
);

router.delete(
  '/payment-methods/:id',
  async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      if (!req.user) {
        throw new AppError('Unauthorized', 401);
      }
      await stripeService.deletePaymentMethod(req.params.id);
      res.status(204).send();
    } catch (error) {
      next(error);
    }
  }
);

export default router;
