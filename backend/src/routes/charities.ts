import { Router, Request, Response } from 'express';
import * as charityService from '../services/charityService';

const router = Router();

router.get('/', (_req: Request, res: Response) => {
  const charities = charityService.getCharities();
  res.json(charities);
});

router.get('/:id', (req: Request, res: Response) => {
  const charity = charityService.getCharityById(req.params.id);
  if (!charity) {
    res.status(404).json({ error: 'Charity not found' });
    return;
  }
  res.json(charity);
});

export default router;
