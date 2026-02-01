-- Wake Up Stakes Database Schema
-- Run this in Supabase SQL Editor

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users table
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    stripe_customer_id VARCHAR(255),
    monthly_limit DECIMAL(10, 2),
    timezone VARCHAR(50) DEFAULT 'UTC'
);

-- Create index on email for faster lookups
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_stripe_customer ON users(stripe_customer_id);

-- Alarms table
CREATE TABLE IF NOT EXISTS alarms (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    alarm_time TIME NOT NULL,
    penalty_amount DECIMAL(10, 2) DEFAULT 2.00,
    destination_type VARCHAR(20) NOT NULL CHECK (destination_type IN ('charity', 'friend', 'penalty_pot')),
    destination_id VARCHAR(255) NOT NULL,
    active BOOLEAN DEFAULT TRUE,
    days_of_week INTEGER[] DEFAULT ARRAY[1,2,3,4,5],
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_alarms_user ON alarms(user_id);
CREATE INDEX IF NOT EXISTS idx_alarms_active ON alarms(active);

-- Snoozes table
CREATE TABLE IF NOT EXISTS snoozes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    alarm_id UUID NOT NULL REFERENCES alarms(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    snoozed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    charge_amount DECIMAL(10, 2) NOT NULL,
    charge_id VARCHAR(255),
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'failed')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_snoozes_user ON snoozes(user_id);
CREATE INDEX IF NOT EXISTS idx_snoozes_alarm ON snoozes(alarm_id);
CREATE INDEX IF NOT EXISTS idx_snoozes_snoozed_at ON snoozes(snoozed_at);

-- Transactions table
CREATE TABLE IF NOT EXISTS transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    amount DECIMAL(10, 2) NOT NULL,
    type VARCHAR(20) NOT NULL CHECK (type IN ('snooze_charge', 'refund')),
    destination VARCHAR(255) NOT NULL,
    stripe_charge_id VARCHAR(255),
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'failed')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_transactions_user ON transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_transactions_created_at ON transactions(created_at);
CREATE INDEX IF NOT EXISTS idx_transactions_status ON transactions(status);

-- Wake ups table (to track successful wake ups)
CREATE TABLE IF NOT EXISTS wake_ups (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    alarm_id UUID NOT NULL REFERENCES alarms(id) ON DELETE CASCADE,
    woke_up_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_wake_ups_user ON wake_ups(user_id);
CREATE INDEX IF NOT EXISTS idx_wake_ups_alarm ON wake_ups(alarm_id);
CREATE INDEX IF NOT EXISTS idx_wake_ups_woke_up_at ON wake_ups(woke_up_at);

-- User stats table (for caching aggregated stats)
CREATE TABLE IF NOT EXISTS user_stats (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    current_streak INTEGER DEFAULT 0,
    longest_streak INTEGER DEFAULT 0,
    total_snoozes INTEGER DEFAULT 0,
    total_charged DECIMAL(10, 2) DEFAULT 0,
    total_wake_ups INTEGER DEFAULT 0,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Function to increment snooze count
CREATE OR REPLACE FUNCTION increment_snooze_count(p_user_id UUID)
RETURNS VOID AS $$
BEGIN
    INSERT INTO user_stats (user_id, total_snoozes, total_charged)
    VALUES (p_user_id, 1, 0)
    ON CONFLICT (user_id) DO UPDATE
    SET total_snoozes = user_stats.total_snoozes + 1,
        updated_at = NOW();
END;
$$ LANGUAGE plpgsql;

-- Function to increment wake up count
CREATE OR REPLACE FUNCTION increment_wakeup_count(p_user_id UUID)
RETURNS VOID AS $$
BEGIN
    INSERT INTO user_stats (user_id, total_wake_ups)
    VALUES (p_user_id, 1)
    ON CONFLICT (user_id) DO UPDATE
    SET total_wake_ups = user_stats.total_wake_ups + 1,
        updated_at = NOW();
END;
$$ LANGUAGE plpgsql;

-- Trigger to update total_charged when transaction is completed
CREATE OR REPLACE FUNCTION update_total_charged()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'completed' AND NEW.type = 'snooze_charge' THEN
        INSERT INTO user_stats (user_id, total_charged)
        VALUES (NEW.user_id, NEW.amount)
        ON CONFLICT (user_id) DO UPDATE
        SET total_charged = user_stats.total_charged + NEW.amount,
            updated_at = NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_total_charged
AFTER INSERT ON transactions
FOR EACH ROW EXECUTE FUNCTION update_total_charged();

-- Enable Row Level Security
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE alarms ENABLE ROW LEVEL SECURITY;
ALTER TABLE snoozes ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE wake_ups ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_stats ENABLE ROW LEVEL SECURITY;

-- Note: RLS policies should be added based on authentication method
-- For service role access (backend), these are bypassed
