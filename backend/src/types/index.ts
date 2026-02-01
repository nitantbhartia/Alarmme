export type DestinationType = 'charity' | 'friend' | 'penalty_pot';
export type TransactionType = 'snooze_charge' | 'refund';
export type TransactionStatus = 'pending' | 'completed' | 'failed';
export type SnoozeStatus = 'pending' | 'completed' | 'failed';

export interface User {
  id: string;
  email: string;
  password_hash: string;
  created_at: string;
  updated_at: string;
  stripe_customer_id: string | null;
  monthly_limit: number | null;
  timezone: string;
}

export interface Alarm {
  id: string;
  user_id: string;
  alarm_time: string;
  penalty_amount: number;
  destination_type: DestinationType;
  destination_id: string;
  active: boolean;
  days_of_week: number[];
  created_at: string;
  updated_at: string;
}

export interface Snooze {
  id: string;
  alarm_id: string;
  user_id: string;
  snoozed_at: string;
  charge_amount: number;
  charge_id: string | null;
  status: SnoozeStatus;
  created_at: string;
}

export interface Transaction {
  id: string;
  user_id: string;
  amount: number;
  type: TransactionType;
  destination: string;
  stripe_charge_id: string | null;
  status: TransactionStatus;
  created_at: string;
}

export interface Charity {
  id: string;
  name: string;
  description: string;
  logo_url: string | null;
}

export interface UserStats {
  current_streak: number;
  longest_streak: number;
  total_snoozes: number;
  total_charged: number;
  total_wake_ups: number;
}

export interface JWTPayload {
  userId: string;
  email: string;
}

export interface AuthenticatedRequest extends Express.Request {
  user?: JWTPayload;
}
