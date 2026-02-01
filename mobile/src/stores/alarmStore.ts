import { create } from 'zustand';
import { api } from '../services/api';
import { Alarm, CreateAlarmInput, UserStats } from '../types';

interface AlarmState {
  alarms: Alarm[];
  stats: UserStats | null;
  isLoading: boolean;
  error: string | null;
  activeAlarm: Alarm | null;

  loadAlarms: () => Promise<void>;
  loadStats: () => Promise<void>;
  createAlarm: (input: CreateAlarmInput) => Promise<Alarm>;
  updateAlarm: (alarmId: string, updates: Partial<Alarm>) => Promise<Alarm>;
  deleteAlarm: (alarmId: string) => Promise<void>;
  toggleAlarm: (alarmId: string) => Promise<Alarm>;
  recordSnooze: (alarmId: string, duration?: number) => Promise<{ message: string; streak: number }>;
  recordWakeUp: (alarmId: string) => Promise<{ message: string; streak: number }>;
  setActiveAlarm: (alarm: Alarm | null) => void;
  clearError: () => void;
}

export const useAlarmStore = create<AlarmState>((set, get) => ({
  alarms: [],
  stats: null,
  isLoading: false,
  error: null,
  activeAlarm: null,

  loadAlarms: async () => {
    set({ isLoading: true, error: null });
    try {
      const alarms = await api.getAlarms();
      set({ alarms, isLoading: false });
    } catch (error: any) {
      const message = error.response?.data?.error || 'Failed to load alarms';
      set({ error: message, isLoading: false });
    }
  },

  loadStats: async () => {
    try {
      const stats = await api.getUserStats();
      set({ stats });
    } catch (error: any) {
      console.error('Failed to load stats:', error);
    }
  },

  createAlarm: async (input: CreateAlarmInput) => {
    set({ isLoading: true, error: null });
    try {
      const alarm = await api.createAlarm(input);
      set((state) => ({
        alarms: [...state.alarms, alarm],
        isLoading: false,
      }));
      return alarm;
    } catch (error: any) {
      const message = error.response?.data?.error || 'Failed to create alarm';
      set({ error: message, isLoading: false });
      throw new Error(message);
    }
  },

  updateAlarm: async (alarmId: string, updates: Partial<Alarm>) => {
    set({ isLoading: true, error: null });
    try {
      const alarm = await api.updateAlarm(alarmId, updates);
      set((state) => ({
        alarms: state.alarms.map((a) => (a.id === alarmId ? alarm : a)),
        isLoading: false,
      }));
      return alarm;
    } catch (error: any) {
      const message = error.response?.data?.error || 'Failed to update alarm';
      set({ error: message, isLoading: false });
      throw new Error(message);
    }
  },

  deleteAlarm: async (alarmId: string) => {
    set({ isLoading: true, error: null });
    try {
      await api.deleteAlarm(alarmId);
      set((state) => ({
        alarms: state.alarms.filter((a) => a.id !== alarmId),
        isLoading: false,
      }));
    } catch (error: any) {
      const message = error.response?.data?.error || 'Failed to delete alarm';
      set({ error: message, isLoading: false });
      throw new Error(message);
    }
  },

  toggleAlarm: async (alarmId: string) => {
    try {
      const alarm = await api.toggleAlarm(alarmId);
      set((state) => ({
        alarms: state.alarms.map((a) => (a.id === alarmId ? alarm : a)),
      }));
      return alarm;
    } catch (error: any) {
      const message = error.response?.data?.error || 'Failed to toggle alarm';
      set({ error: message });
      throw new Error(message);
    }
  },

  recordSnooze: async (alarmId: string, duration?: number) => {
    try {
      const result = await api.recordSnooze(alarmId, duration);
      set((state) => ({
        stats: state.stats
          ? {
              ...state.stats,
              current_streak: 0,
              total_snoozes: state.stats.total_snoozes + 1,
              total_charged: state.stats.total_charged + result.snooze.charge_amount,
            }
          : null,
      }));
      return { message: result.message, streak: 0 };
    } catch (error: any) {
      const message = error.response?.data?.error || 'Failed to record snooze';
      throw new Error(message);
    }
  },

  recordWakeUp: async (alarmId: string) => {
    try {
      const result = await api.recordWakeUp(alarmId);
      set((state) => ({
        stats: state.stats
          ? {
              ...state.stats,
              current_streak: result.streak,
              longest_streak: Math.max(state.stats.longest_streak, result.streak),
              total_wake_ups: state.stats.total_wake_ups + 1,
            }
          : null,
      }));
      return result;
    } catch (error: any) {
      const message = error.response?.data?.error || 'Failed to record wake up';
      throw new Error(message);
    }
  },

  setActiveAlarm: (alarm: Alarm | null) => set({ activeAlarm: alarm }),

  clearError: () => set({ error: null }),
}));
