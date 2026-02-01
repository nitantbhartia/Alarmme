# Wake Up Stakes

Financial accountability app to help users build consistent wake-up habits. When users snooze their alarm, money is charged to their account and goes to charity or a penalty pot.

## Project Structure

```
Alarmme/
├── backend/          # Node.js/Express API
│   ├── src/
│   │   ├── routes/       # API route handlers
│   │   ├── services/     # Business logic
│   │   ├── middleware/   # Auth, error handling
│   │   ├── types/        # TypeScript types
│   │   └── utils/        # Config, Supabase, Stripe
│   └── supabase/
│       └── migrations/   # Database schema
├── mobile/           # React Native (Expo) app
│   ├── src/
│   │   ├── screens/      # App screens
│   │   ├── navigation/   # React Navigation setup
│   │   ├── stores/       # Zustand state management
│   │   ├── services/     # API client, notifications
│   │   ├── types/        # TypeScript types
│   │   └── utils/        # Constants, helpers
│   └── App.tsx
└── package.json      # Monorepo config
```

## Features (MVP)

- **User Authentication**: Email/password signup and login
- **Payment Integration**: Stripe for card storage and charging
- **Alarm Management**: Create, edit, delete alarms with custom times
- **Snooze Penalties**: Automatic charging when user snoozes
- **Streak Tracking**: Track consecutive wake-up days
- **Dashboard**: View stats, streaks, and today's alarms
- **Transaction History**: View all penalty charges

## Tech Stack

- **Backend**: Node.js, Express, TypeScript
- **Database**: PostgreSQL via Supabase
- **Authentication**: JWT tokens
- **Payments**: Stripe
- **Mobile**: React Native with Expo
- **State Management**: Zustand
- **Navigation**: React Navigation

## Getting Started

### Prerequisites

- Node.js 18+
- npm or yarn
- Expo CLI
- Supabase account
- Stripe account

### Backend Setup

1. Navigate to the backend directory:
   ```bash
   cd backend
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Copy environment variables:
   ```bash
   cp .env.example .env
   ```

4. Update `.env` with your Supabase and Stripe credentials

5. Run the database migration in Supabase SQL Editor:
   - Open `supabase/migrations/001_initial_schema.sql`
   - Execute in Supabase SQL Editor

6. Start the development server:
   ```bash
   npm run dev
   ```

### Mobile Setup

1. Navigate to the mobile directory:
   ```bash
   cd mobile
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Update API URL in `src/utils/constants.ts`

4. Start Expo:
   ```bash
   npm start
   ```

5. Scan QR code with Expo Go app (iOS/Android)

## API Endpoints

### Authentication
- `POST /api/auth/signup` - Create account
- `POST /api/auth/login` - Login
- `POST /api/auth/logout` - Logout
- `POST /api/auth/refresh` - Refresh token

### User
- `GET /api/user` - Get profile
- `PUT /api/user` - Update profile
- `GET /api/user/stats` - Get user stats
- `POST /api/user/payment-method/setup` - Get Stripe setup intent
- `GET /api/user/payment-methods` - List payment methods

### Alarms
- `POST /api/alarms` - Create alarm
- `GET /api/alarms` - List alarms
- `PUT /api/alarms/:id` - Update alarm
- `DELETE /api/alarms/:id` - Delete alarm
- `POST /api/alarms/:id/snooze` - Record snooze (charges card)
- `POST /api/alarms/:id/wake-up` - Record successful wake-up

### Transactions
- `GET /api/transactions` - List transactions
- `GET /api/charities` - List available charities

## Environment Variables

### Backend (.env)
```
PORT=3000
NODE_ENV=development
SUPABASE_URL=your_supabase_url
SUPABASE_ANON_KEY=your_supabase_anon_key
SUPABASE_SERVICE_ROLE_KEY=your_supabase_service_role_key
JWT_SECRET=your_jwt_secret_min_32_chars
JWT_EXPIRES_IN=7d
STRIPE_SECRET_KEY=sk_test_xxx
STRIPE_WEBHOOK_SECRET=whsec_xxx
```

## License

MIT
