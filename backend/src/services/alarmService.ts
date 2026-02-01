import { v4 as uuidv4 } from 'uuid';
import { supabase } from '../utils/supabase';
import { Alarm, DestinationType } from '../types';
import { AppError } from '../middleware/errorHandler';

export interface CreateAlarmInput {
  alarm_time: string;
  penalty_amount?: number;
  destination_type: DestinationType;
  destination_id: string;
  days_of_week?: number[];
}

export interface UpdateAlarmInput {
  alarm_time?: string;
  penalty_amount?: number;
  destination_type?: DestinationType;
  destination_id?: string;
  active?: boolean;
  days_of_week?: number[];
}

export async function createAlarm(
  userId: string,
  input: CreateAlarmInput
): Promise<Alarm> {
  const alarmId = uuidv4();

  const { data: alarm, error } = await supabase
    .from('alarms')
    .insert({
      id: alarmId,
      user_id: userId,
      alarm_time: input.alarm_time,
      penalty_amount: input.penalty_amount ?? 2.0,
      destination_type: input.destination_type,
      destination_id: input.destination_id,
      days_of_week: input.days_of_week ?? [1, 2, 3, 4, 5],
      active: true,
    })
    .select()
    .single();

  if (error) {
    throw new AppError('Failed to create alarm', 500);
  }

  return alarm;
}

export async function getAlarms(userId: string): Promise<Alarm[]> {
  const { data: alarms, error } = await supabase
    .from('alarms')
    .select('*')
    .eq('user_id', userId)
    .order('alarm_time', { ascending: true });

  if (error) {
    throw new AppError('Failed to fetch alarms', 500);
  }

  return alarms || [];
}

export async function getAlarmById(
  userId: string,
  alarmId: string
): Promise<Alarm | null> {
  const { data: alarm, error } = await supabase
    .from('alarms')
    .select('*')
    .eq('id', alarmId)
    .eq('user_id', userId)
    .single();

  if (error) {
    return null;
  }

  return alarm;
}

export async function updateAlarm(
  userId: string,
  alarmId: string,
  updates: UpdateAlarmInput
): Promise<Alarm> {
  const existingAlarm = await getAlarmById(userId, alarmId);

  if (!existingAlarm) {
    throw new AppError('Alarm not found', 404);
  }

  const { data: alarm, error } = await supabase
    .from('alarms')
    .update({
      ...updates,
      updated_at: new Date().toISOString(),
    })
    .eq('id', alarmId)
    .eq('user_id', userId)
    .select()
    .single();

  if (error) {
    throw new AppError('Failed to update alarm', 500);
  }

  return alarm;
}

export async function deleteAlarm(
  userId: string,
  alarmId: string
): Promise<void> {
  const existingAlarm = await getAlarmById(userId, alarmId);

  if (!existingAlarm) {
    throw new AppError('Alarm not found', 404);
  }

  const { error } = await supabase
    .from('alarms')
    .delete()
    .eq('id', alarmId)
    .eq('user_id', userId);

  if (error) {
    throw new AppError('Failed to delete alarm', 500);
  }
}

export async function toggleAlarm(
  userId: string,
  alarmId: string
): Promise<Alarm> {
  const existingAlarm = await getAlarmById(userId, alarmId);

  if (!existingAlarm) {
    throw new AppError('Alarm not found', 404);
  }

  return updateAlarm(userId, alarmId, { active: !existingAlarm.active });
}
