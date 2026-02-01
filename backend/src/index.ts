import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { config, validateConfig } from './utils/config';
import routes from './routes';
import { errorHandler, notFoundHandler } from './middleware/errorHandler';

validateConfig();

const app = express();

app.use(helmet());
app.use(cors());
app.use(express.json());

app.get('/health', (_req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

app.use('/api', routes);

app.use(notFoundHandler);
app.use(errorHandler);

const PORT = config.port;

app.listen(PORT, () => {
  console.log(`Wake Up Stakes API running on port ${PORT}`);
  console.log(`Environment: ${config.nodeEnv}`);
});

export default app;
