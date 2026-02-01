export const API_BASE_URL = __DEV__
  ? 'http://localhost:3000/api'
  : 'https://api.wakeupstakes.com/api';

export const STRIPE_PUBLISHABLE_KEY = __DEV__
  ? 'pk_test_your_stripe_publishable_key'
  : 'pk_live_your_stripe_publishable_key';

export const DAYS_OF_WEEK = [
  { id: 0, label: 'Sun', short: 'S' },
  { id: 1, label: 'Mon', short: 'M' },
  { id: 2, label: 'Tue', short: 'T' },
  { id: 3, label: 'Wed', short: 'W' },
  { id: 4, label: 'Thu', short: 'T' },
  { id: 5, label: 'Fri', short: 'F' },
  { id: 6, label: 'Sat', short: 'S' },
];

export const SNOOZE_DURATIONS = [
  { value: 5, label: '5 min' },
  { value: 10, label: '10 min' },
  { value: 15, label: '15 min' },
];

export const PENALTY_AMOUNTS = [
  { value: 1, label: '$1' },
  { value: 2, label: '$2' },
  { value: 5, label: '$5' },
  { value: 10, label: '$10' },
];

export const COLORS = {
  primary: '#6C63FF',
  secondary: '#FF6B6B',
  success: '#4CAF50',
  warning: '#FFC107',
  error: '#F44336',
  background: '#1a1a2e',
  card: '#16213e',
  surface: '#0f3460',
  text: '#FFFFFF',
  textSecondary: '#A0A0A0',
  border: '#2a2a4e',
};
