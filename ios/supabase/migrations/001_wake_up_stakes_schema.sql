-- Wake Up Stakes iOS App Database Schema
-- Run this in Supabase SQL Editor

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ======================
-- USERS TABLE
-- ======================
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) UNIQUE NOT NULL,
    name VARCHAR(255),
    avatar_url TEXT,
    stripe_account_id VARCHAR(255),  -- Stripe Connect account for receiving payments
    stripe_customer_id VARCHAR(255), -- Stripe customer for making payments
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_stripe_account ON users(stripe_account_id);
CREATE INDEX idx_users_stripe_customer ON users(stripe_customer_id);

-- ======================
-- ALARMS TABLE
-- ======================
CREATE TABLE IF NOT EXISTS alarms (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    time TIME NOT NULL,
    days INTEGER[] NOT NULL DEFAULT ARRAY[2,3,4,5,6], -- Mon-Fri (1=Sun, 2=Mon, etc.)
    is_active BOOLEAN DEFAULT TRUE,
    stake_amount DECIMAL(10,2) NOT NULL DEFAULT 5.00,
    escalation_enabled BOOLEAN DEFAULT FALSE,
    escalation_multiplier DECIMAL(4,2) DEFAULT 1.50,
    daily_cap DECIMAL(10,2),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_alarms_user ON alarms(user_id);
CREATE INDEX idx_alarms_active ON alarms(is_active) WHERE is_active = TRUE;

-- ======================
-- PARTNERSHIPS TABLE
-- ======================
CREATE TABLE IF NOT EXISTS partnerships (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    staker_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    partner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'active', 'declined', 'ended')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(staker_id, partner_id)
);

CREATE INDEX idx_partnerships_staker ON partnerships(staker_id);
CREATE INDEX idx_partnerships_partner ON partnerships(partner_id);
CREATE INDEX idx_partnerships_status ON partnerships(status);

-- ======================
-- ALARM EVENTS TABLE
-- ======================
CREATE TABLE IF NOT EXISTS alarm_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    alarm_id UUID NOT NULL REFERENCES alarms(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    result VARCHAR(20) NOT NULL CHECK (result IN ('woke_up', 'snoozed', 'dismissed', 'missed')),
    snooze_count INTEGER DEFAULT 0,
    total_paid DECIMAL(10,2) DEFAULT 0,
    partner_paid_to UUID REFERENCES users(id),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_alarm_events_alarm ON alarm_events(alarm_id);
CREATE INDEX idx_alarm_events_date ON alarm_events(date);
CREATE INDEX idx_alarm_events_result ON alarm_events(result);

-- ======================
-- STREAKS TABLE
-- ======================
CREATE TABLE IF NOT EXISTS streaks (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    current_streak INTEGER DEFAULT 0,
    longest_streak INTEGER DEFAULT 0,
    last_wake_date DATE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_streaks_user ON streaks(user_id);

-- ======================
-- TRANSACTIONS TABLE
-- ======================
CREATE TABLE IF NOT EXISTS transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    from_user UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    to_user UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    amount DECIMAL(10,2) NOT NULL,
    alarm_event_id UUID REFERENCES alarm_events(id),
    stripe_payment_id VARCHAR(255),
    status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'completed', 'failed', 'refunded')),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_transactions_from ON transactions(from_user);
CREATE INDEX idx_transactions_to ON transactions(to_user);
CREATE INDEX idx_transactions_status ON transactions(status);
CREATE INDEX idx_transactions_created ON transactions(created_at);

-- ======================
-- FUNCTIONS
-- ======================

-- Function to update streak after wake-up
CREATE OR REPLACE FUNCTION update_streak_on_wakeup()
RETURNS TRIGGER AS $$
DECLARE
    v_user_id UUID;
    v_last_wake DATE;
    v_current_streak INTEGER;
    v_longest_streak INTEGER;
BEGIN
    -- Get user_id from alarm
    SELECT user_id INTO v_user_id FROM alarms WHERE id = NEW.alarm_id;

    -- Only process if result is 'woke_up'
    IF NEW.result = 'woke_up' THEN
        -- Get current streak info
        SELECT last_wake_date, current_streak, longest_streak
        INTO v_last_wake, v_current_streak, v_longest_streak
        FROM streaks WHERE user_id = v_user_id;

        -- Calculate new streak
        IF v_last_wake IS NULL THEN
            v_current_streak := 1;
        ELSIF NEW.date - v_last_wake = 1 THEN
            v_current_streak := v_current_streak + 1;
        ELSIF NEW.date = v_last_wake THEN
            -- Same day, no change
            RETURN NEW;
        ELSE
            v_current_streak := 1;
        END IF;

        v_longest_streak := GREATEST(COALESCE(v_longest_streak, 0), v_current_streak);

        -- Upsert streak
        INSERT INTO streaks (user_id, current_streak, longest_streak, last_wake_date, updated_at)
        VALUES (v_user_id, v_current_streak, v_longest_streak, NEW.date, NOW())
        ON CONFLICT (user_id) DO UPDATE SET
            current_streak = EXCLUDED.current_streak,
            longest_streak = EXCLUDED.longest_streak,
            last_wake_date = EXCLUDED.last_wake_date,
            updated_at = NOW();

    ELSIF NEW.result = 'snoozed' THEN
        -- Reset streak on snooze
        UPDATE streaks SET current_streak = 0, updated_at = NOW()
        WHERE user_id = v_user_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger for streak updates
DROP TRIGGER IF EXISTS trigger_update_streak ON alarm_events;
CREATE TRIGGER trigger_update_streak
    AFTER INSERT ON alarm_events
    FOR EACH ROW
    EXECUTE FUNCTION update_streak_on_wakeup();

-- Function to get user stats
CREATE OR REPLACE FUNCTION get_user_stats(p_user_id UUID)
RETURNS TABLE (
    current_streak INTEGER,
    longest_streak INTEGER,
    total_wakeups BIGINT,
    total_snoozes BIGINT,
    total_paid DECIMAL,
    total_earned DECIMAL,
    success_rate DECIMAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        COALESCE(s.current_streak, 0)::INTEGER,
        COALESCE(s.longest_streak, 0)::INTEGER,
        COUNT(ae.id) FILTER (WHERE ae.result = 'woke_up'),
        COUNT(ae.id) FILTER (WHERE ae.result = 'snoozed'),
        COALESCE(SUM(t_out.amount), 0),
        COALESCE(SUM(t_in.amount), 0),
        CASE
            WHEN COUNT(ae.id) > 0 THEN
                (COUNT(ae.id) FILTER (WHERE ae.result = 'woke_up')::DECIMAL / COUNT(ae.id)::DECIMAL) * 100
            ELSE 0
        END
    FROM users u
    LEFT JOIN streaks s ON s.user_id = u.id
    LEFT JOIN alarms a ON a.user_id = u.id
    LEFT JOIN alarm_events ae ON ae.alarm_id = a.id
    LEFT JOIN transactions t_out ON t_out.from_user = u.id AND t_out.status = 'completed'
    LEFT JOIN transactions t_in ON t_in.to_user = u.id AND t_in.status = 'completed'
    WHERE u.id = p_user_id
    GROUP BY s.current_streak, s.longest_streak;
END;
$$ LANGUAGE plpgsql;

-- ======================
-- ROW LEVEL SECURITY
-- ======================

ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE alarms ENABLE ROW LEVEL SECURITY;
ALTER TABLE partnerships ENABLE ROW LEVEL SECURITY;
ALTER TABLE alarm_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE streaks ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;

-- Users can read their own data
CREATE POLICY users_select_own ON users FOR SELECT USING (auth.uid() = id);
CREATE POLICY users_update_own ON users FOR UPDATE USING (auth.uid() = id);

-- Alarms: users can manage their own alarms
CREATE POLICY alarms_all_own ON alarms FOR ALL USING (auth.uid() = user_id);

-- Partnerships: users can see partnerships they're part of
CREATE POLICY partnerships_select ON partnerships FOR SELECT
    USING (auth.uid() = staker_id OR auth.uid() = partner_id);
CREATE POLICY partnerships_insert ON partnerships FOR INSERT
    WITH CHECK (auth.uid() = staker_id);
CREATE POLICY partnerships_update ON partnerships FOR UPDATE
    USING (auth.uid() = staker_id OR auth.uid() = partner_id);

-- Alarm events: users can see events for their alarms
CREATE POLICY alarm_events_select ON alarm_events FOR SELECT
    USING (EXISTS (SELECT 1 FROM alarms WHERE alarms.id = alarm_events.alarm_id AND alarms.user_id = auth.uid()));
CREATE POLICY alarm_events_insert ON alarm_events FOR INSERT
    WITH CHECK (EXISTS (SELECT 1 FROM alarms WHERE alarms.id = alarm_events.alarm_id AND alarms.user_id = auth.uid()));

-- Streaks: users can see their own streaks
CREATE POLICY streaks_all_own ON streaks FOR ALL USING (auth.uid() = user_id);

-- Transactions: users can see transactions they're part of
CREATE POLICY transactions_select ON transactions FOR SELECT
    USING (auth.uid() = from_user OR auth.uid() = to_user);
CREATE POLICY transactions_insert ON transactions FOR INSERT
    WITH CHECK (auth.uid() = from_user);

-- ======================
-- SEED DATA (Removable)
-- ======================

-- This section can be removed after testing
-- INSERT INTO users (id, email, name) VALUES
--     ('11111111-1111-1111-1111-111111111111', 'demo@example.com', 'Demo User'),
--     ('22222222-2222-2222-2222-222222222222', 'partner@example.com', 'Demo Partner');
