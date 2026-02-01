import axios, { AxiosInstance } from 'axios';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { API_BASE_URL } from '../utils/constants';
import {
  User,
  Alarm,
  Snooze,
  Transaction,
  Charity,
  UserStats,
  AuthResponse,
  CreateAlarmInput,
  PaymentMethod,
} from '../types';

const TOKEN_KEY = 'auth_token';

class ApiService {
  private client: AxiosInstance;
  private token: string | null = null;

  constructor() {
    this.client = axios.create({
      baseURL: API_BASE_URL,
      headers: {
        'Content-Type': 'application/json',
      },
    });

    this.client.interceptors.request.use(async (config) => {
      if (!this.token) {
        this.token = await AsyncStorage.getItem(TOKEN_KEY);
      }
      if (this.token) {
        config.headers.Authorization = `Bearer ${this.token}`;
      }
      return config;
    });

    this.client.interceptors.response.use(
      (response) => response,
      (error) => {
        if (error.response?.status === 401) {
          this.clearToken();
        }
        return Promise.reject(error);
      }
    );
  }

  async setToken(token: string): Promise<void> {
    this.token = token;
    await AsyncStorage.setItem(TOKEN_KEY, token);
  }

  async clearToken(): Promise<void> {
    this.token = null;
    await AsyncStorage.removeItem(TOKEN_KEY);
  }

  async getToken(): Promise<string | null> {
    if (!this.token) {
      this.token = await AsyncStorage.getItem(TOKEN_KEY);
    }
    return this.token;
  }

  // Auth
  async signup(email: string, password: string, timezone?: string): Promise<AuthResponse> {
    const { data } = await this.client.post<AuthResponse>('/auth/signup', {
      email,
      password,
      timezone,
    });
    await this.setToken(data.token);
    return data;
  }

  async login(email: string, password: string): Promise<AuthResponse> {
    const { data } = await this.client.post<AuthResponse>('/auth/login', {
      email,
      password,
    });
    await this.setToken(data.token);
    return data;
  }

  async logout(): Promise<void> {
    try {
      await this.client.post('/auth/logout');
    } finally {
      await this.clearToken();
    }
  }

  // User
  async getUser(): Promise<User> {
    const { data } = await this.client.get<User>('/user');
    return data;
  }

  async updateUser(updates: Partial<User>): Promise<User> {
    const { data } = await this.client.put<User>('/user', updates);
    return data;
  }

  async getUserStats(): Promise<UserStats> {
    const { data } = await this.client.get<UserStats>('/user/stats');
    return data;
  }

  // Payment Methods
  async getPaymentSetupIntent(): Promise<{ clientSecret: string }> {
    const { data } = await this.client.post<{ clientSecret: string }>(
      '/user/payment-method/setup'
    );
    return data;
  }

  async getPaymentMethods(): Promise<PaymentMethod[]> {
    const { data } = await this.client.get<PaymentMethod[]>('/user/payment-methods');
    return data;
  }

  async setDefaultPaymentMethod(paymentMethodId: string): Promise<void> {
    await this.client.post(`/user/payment-methods/${paymentMethodId}/default`);
  }

  async deletePaymentMethod(paymentMethodId: string): Promise<void> {
    await this.client.delete(`/user/payment-methods/${paymentMethodId}`);
  }

  // Alarms
  async createAlarm(input: CreateAlarmInput): Promise<Alarm> {
    const { data } = await this.client.post<Alarm>('/alarms', input);
    return data;
  }

  async getAlarms(): Promise<Alarm[]> {
    const { data } = await this.client.get<Alarm[]>('/alarms');
    return data;
  }

  async getAlarm(alarmId: string): Promise<Alarm> {
    const { data } = await this.client.get<Alarm>(`/alarms/${alarmId}`);
    return data;
  }

  async updateAlarm(alarmId: string, updates: Partial<Alarm>): Promise<Alarm> {
    const { data } = await this.client.put<Alarm>(`/alarms/${alarmId}`, updates);
    return data;
  }

  async deleteAlarm(alarmId: string): Promise<void> {
    await this.client.delete(`/alarms/${alarmId}`);
  }

  async toggleAlarm(alarmId: string): Promise<Alarm> {
    const { data } = await this.client.post<Alarm>(`/alarms/${alarmId}/toggle`);
    return data;
  }

  async recordSnooze(
    alarmId: string,
    duration?: number
  ): Promise<{ message: string; snooze: Snooze; transaction: Transaction }> {
    const { data } = await this.client.post(`/alarms/${alarmId}/snooze`, { duration });
    return data;
  }

  async recordWakeUp(alarmId: string): Promise<{ message: string; streak: number }> {
    const { data } = await this.client.post(`/alarms/${alarmId}/wake-up`);
    return data;
  }

  async getAlarmHistory(
    alarmId: string,
    limit?: number,
    offset?: number
  ): Promise<Snooze[]> {
    const { data } = await this.client.get<Snooze[]>(`/alarms/${alarmId}/history`, {
      params: { limit, offset },
    });
    return data;
  }

  // Transactions
  async getTransactions(
    limit?: number,
    offset?: number,
    status?: string,
    startDate?: string,
    endDate?: string
  ): Promise<Transaction[]> {
    const { data } = await this.client.get<Transaction[]>('/transactions', {
      params: { limit, offset, status, startDate, endDate },
    });
    return data;
  }

  // Charities
  async getCharities(): Promise<Charity[]> {
    const { data } = await this.client.get<Charity[]>('/charities');
    return data;
  }
}

export const api = new ApiService();
