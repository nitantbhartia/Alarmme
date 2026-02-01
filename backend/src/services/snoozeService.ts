import { v4 as uuidv4 } from 'uuid';
import { supabase } from '../utils/supabase';
import { Snooze, Transaction, UserStats } from '../types';
import { AppError } from '../middleware/errorHandler';
import * as stripeService from './stripeService';
import * as alarmService from './alarmService';

export interface SnoozeResult {
  snooze: Snooze;
  transaction: Transaction;
  chargeId: string;
}

export async function recordSnooze(
  userId: string,
  alarmId: string,
  snoozeDuration: number = 5
): Promise<SnoozeResult> {
  const alarm = await alarmService.getAlarmById(userId, alarmId);

  if (!alarm) {
    throw new AppError('Alarm not found', 404);
  }

  const { data: user } = await supabase
    .from('users')
    .select('stripe_customer_id, email, monthly_limit')
    .eq('id', userId)
    .single();

  if (!user?.stripe_customer_id) {
    throw new AppError('Payment method not configured', 400);
  }

  if (user.monthly_limit) {
    const monthlyTotal = await getMonthlyChargeTotal(userId);
    if (monthlyTotal + alarm.penalty_amount > user.monthly_limit) {
      throw new AppError('Monthly spending limit reached', 400);
    }
  }

  const snoozeId = uuidv4();
  const transactionId = uuidv4();

  let chargeResult;
  try {
    chargeResult = await stripeService.chargeCard(
      user.stripe_customer_id,
      alarm.penalty_amount,
      `Wake Up Stakes - Snooze penalty (${snoozeDuration} min)`
    );
  } catch (error) {
    const { data: snooze } = await supabase
      .from('snoozes')
      .insert({
        id: snoozeId,
        alarm_id: alarmId,
        user_id: userId,
        snoozed_at: new Date().toISOString(),
        charge_amount: alarm.penalty_amount,
        charge_id: null,
        status: 'failed',
      })
      .select()
      .single();

    const { data: transaction } = await supabase
      .from('transactions')
      .insert({
        id: transactionId,
        user_id: userId,
        amount: alarm.penalty_amount,
        type: 'snooze_charge',
        destination: getDestinationName(alarm.destination_type, alarm.destination_id),
        stripe_charge_id: null,
        status: 'failed',
      })
      .select()
      .single();

    throw new AppError('Payment failed. Snooze recorded but not charged.', 402);
  }

  const { data: snooze, error: snoozeError } = await supabase
    .from('snoozes')
    .insert({
      id: snoozeId,
      alarm_id: alarmId,
      user_id: userId,
      snoozed_at: new Date().toISOString(),
      charge_amount: alarm.penalty_amount,
      charge_id: chargeResult.chargeId,
      status: 'completed',
    })
    .select()
    .single();

  if (snoozeError) {
    throw new AppError('Failed to record snooze', 500);
  }

  const { data: transaction, error: transactionError } = await supabase
    .from('transactions')
    .insert({
      id: transactionId,
      user_id: userId,
      amount: alarm.penalty_amount,
      type: 'snooze_charge',
      destination: getDestinationName(alarm.destination_type, alarm.destination_id),
      stripe_charge_id: chargeResult.chargeId,
      status: 'completed',
    })
    .select()
    .single();

  if (transactionError) {
    throw new AppError('Failed to record transaction', 500);
  }

  await resetStreak(userId);

  return {
    snooze,
    transaction,
    chargeId: chargeResult.chargeId,
  };
}

export async function recordWakeUp(
  userId: string,
  alarmId: string
): Promise<{ streak: number }> {
  const alarm = await alarmService.getAlarmById(userId, alarmId);

  if (!alarm) {
    throw new AppError('Alarm not found', 404);
  }

  const today = new Date().toISOString().split('T')[0];

  const { data: existingWakeUp } = await supabase
    .from('wake_ups')
    .select('id')
    .eq('user_id', userId)
    .eq('alarm_id', alarmId)
    .gte('created_at', `${today}T00:00:00`)
    .lte('created_at', `${today}T23:59:59`)
    .single();

  if (existingWakeUp) {
    const stats = await getUserStats(userId);
    return { streak: stats.current_streak };
  }

  await supabase.from('wake_ups').insert({
    id: uuidv4(),
    user_id: userId,
    alarm_id: alarmId,
    woke_up_at: new Date().toISOString(),
  });

  const newStreak = await incrementStreak(userId);

  return { streak: newStreak };
}

export async function getSnoozeHistory(
  userId: string,
  alarmId?: string,
  limit: number = 50,
  offset: number = 0
): Promise<Snooze[]> {
  let query = supabase
    .from('snoozes')
    .select('*')
    .eq('user_id', userId)
    .order('snoozed_at', { ascending: false })
    .range(offset, offset + limit - 1);

  if (alarmId) {
    query = query.eq('alarm_id', alarmId);
  }

  const { data: snoozes, error } = await query;

  if (error) {
    throw new AppError('Failed to fetch snooze history', 500);
  }

  return snoozes || [];
}

export async function getTransactions(
  userId: string,
  limit: number = 50,
  offset: number = 0,
  status?: string,
  startDate?: string,
  endDate?: string
): Promise<Transaction[]> {
  let query = supabase
    .from('transactions')
    .select('*')
    .eq('user_id', userId)
    .order('created_at', { ascending: false })
    .range(offset, offset + limit - 1);

  if (status) {
    query = query.eq('status', status);
  }

  if (startDate) {
    query = query.gte('created_at', startDate);
  }

  if (endDate) {
    query = query.lte('created_at', endDate);
  }

  const { data: transactions, error } = await query;

  if (error) {
    throw new AppError('Failed to fetch transactions', 500);
  }

  return transactions || [];
}

export async function getUserStats(userId: string): Promise<UserStats> {
  const { data: stats } = await supabase
    .from('user_stats')
    .select('*')
    .eq('user_id', userId)
    .single();

  if (!stats) {
    return {
      current_streak: 0,
      longest_streak: 0,
      total_snoozes: 0,
      total_charged: 0,
      total_wake_ups: 0,
    };
  }

  return {
    current_streak: stats.current_streak || 0,
    longest_streak: stats.longest_streak || 0,
    total_snoozes: stats.total_snoozes || 0,
    total_charged: parseFloat(stats.total_charged) || 0,
    total_wake_ups: stats.total_wake_ups || 0,
  };
}

async function resetStreak(userId: string): Promise<void> {
  await supabase
    .from('user_stats')
    .upsert({
      user_id: userId,
      current_streak: 0,
      updated_at: new Date().toISOString(),
    })
    .eq('user_id', userId);

  await supabase.rpc('increment_snooze_count', { p_user_id: userId });
}

async function incrementStreak(userId: string): Promise<number> {
  const { data: stats } = await supabase
    .from('user_stats')
    .select('current_streak, longest_streak')
    .eq('user_id', userId)
    .single();

  const currentStreak = (stats?.current_streak || 0) + 1;
  const longestStreak = Math.max(currentStreak, stats?.longest_streak || 0);

  await supabase
    .from('user_stats')
    .upsert({
      user_id: userId,
      current_streak: currentStreak,
      longest_streak: longestStreak,
      updated_at: new Date().toISOString(),
    })
    .eq('user_id', userId);

  await supabase.rpc('increment_wakeup_count', { p_user_id: userId });

  return currentStreak;
}

async function getMonthlyChargeTotal(userId: string): Promise<number> {
  const now = new Date();
  const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);

  const { data: transactions } = await supabase
    .from('transactions')
    .select('amount')
    .eq('user_id', userId)
    .eq('status', 'completed')
    .gte('created_at', startOfMonth.toISOString());

  if (!transactions) return 0;

  return transactions.reduce((sum, t) => sum + parseFloat(t.amount), 0);
}

function getDestinationName(type: string, id: string): string {
  if (type === 'penalty_pot') {
    return 'Penalty Pot';
  }
  if (type === 'charity') {
    return id;
  }
  return id;
}
