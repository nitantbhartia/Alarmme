import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { v4 as uuidv4 } from 'uuid';
import { supabase } from '../utils/supabase';
import { config } from '../utils/config';
import { User, JWTPayload } from '../types';
import { AppError } from '../middleware/errorHandler';

const SALT_ROUNDS = 10;

export async function signup(
  email: string,
  password: string,
  timezone: string = 'UTC'
): Promise<{ user: Omit<User, 'password_hash'>; token: string }> {
  const { data: existingUser } = await supabase
    .from('users')
    .select('id')
    .eq('email', email.toLowerCase())
    .single();

  if (existingUser) {
    throw new AppError('Email already registered', 400);
  }

  const passwordHash = await bcrypt.hash(password, SALT_ROUNDS);
  const userId = uuidv4();

  const { data: user, error } = await supabase
    .from('users')
    .insert({
      id: userId,
      email: email.toLowerCase(),
      password_hash: passwordHash,
      timezone,
    })
    .select()
    .single();

  if (error) {
    throw new AppError('Failed to create user', 500);
  }

  const token = generateToken({ userId: user.id, email: user.email });

  const { password_hash, ...userWithoutPassword } = user;
  return { user: userWithoutPassword, token };
}

export async function login(
  email: string,
  password: string
): Promise<{ user: Omit<User, 'password_hash'>; token: string }> {
  const { data: user, error } = await supabase
    .from('users')
    .select('*')
    .eq('email', email.toLowerCase())
    .single();

  if (error || !user) {
    throw new AppError('Invalid email or password', 401);
  }

  const isValidPassword = await bcrypt.compare(password, user.password_hash);

  if (!isValidPassword) {
    throw new AppError('Invalid email or password', 401);
  }

  const token = generateToken({ userId: user.id, email: user.email });

  const { password_hash, ...userWithoutPassword } = user;
  return { user: userWithoutPassword, token };
}

export async function getUserById(
  userId: string
): Promise<Omit<User, 'password_hash'> | null> {
  const { data: user, error } = await supabase
    .from('users')
    .select('*')
    .eq('id', userId)
    .single();

  if (error || !user) {
    return null;
  }

  const { password_hash, ...userWithoutPassword } = user;
  return userWithoutPassword;
}

export async function updateUser(
  userId: string,
  updates: Partial<Pick<User, 'email' | 'timezone' | 'monthly_limit'>>
): Promise<Omit<User, 'password_hash'>> {
  const { data: user, error } = await supabase
    .from('users')
    .update({
      ...updates,
      updated_at: new Date().toISOString(),
    })
    .eq('id', userId)
    .select()
    .single();

  if (error || !user) {
    throw new AppError('Failed to update user', 500);
  }

  const { password_hash, ...userWithoutPassword } = user;
  return userWithoutPassword;
}

export async function updatePassword(
  userId: string,
  currentPassword: string,
  newPassword: string
): Promise<void> {
  const { data: user, error } = await supabase
    .from('users')
    .select('password_hash')
    .eq('id', userId)
    .single();

  if (error || !user) {
    throw new AppError('User not found', 404);
  }

  const isValidPassword = await bcrypt.compare(currentPassword, user.password_hash);

  if (!isValidPassword) {
    throw new AppError('Current password is incorrect', 401);
  }

  const newPasswordHash = await bcrypt.hash(newPassword, SALT_ROUNDS);

  const { error: updateError } = await supabase
    .from('users')
    .update({
      password_hash: newPasswordHash,
      updated_at: new Date().toISOString(),
    })
    .eq('id', userId);

  if (updateError) {
    throw new AppError('Failed to update password', 500);
  }
}

function generateToken(payload: JWTPayload): string {
  return jwt.sign(payload, config.jwt.secret, {
    expiresIn: config.jwt.expiresIn,
  });
}

export function refreshToken(token: string): string {
  try {
    const decoded = jwt.verify(token, config.jwt.secret) as JWTPayload;
    return generateToken({ userId: decoded.userId, email: decoded.email });
  } catch {
    throw new AppError('Invalid token', 401);
  }
}
