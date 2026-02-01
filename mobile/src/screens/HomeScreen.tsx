import React, { useEffect } from 'react';
import {
  View,
  Text,
  StyleSheet,
  ScrollView,
  TouchableOpacity,
  RefreshControl,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { MainTabScreenProps } from '../navigation/types';
import { useAlarmStore } from '../stores/alarmStore';
import { useAuthStore } from '../stores/authStore';
import { COLORS, DAYS_OF_WEEK } from '../utils/constants';
import { format, subDays, isSameDay } from 'date-fns';

type Props = MainTabScreenProps<'Home'>;

export function HomeScreen({ navigation }: Props) {
  const { alarms, stats, isLoading, loadAlarms, loadStats } = useAlarmStore();
  const { user } = useAuthStore();

  useEffect(() => {
    loadAlarms();
    loadStats();
  }, []);

  const onRefresh = () => {
    loadAlarms();
    loadStats();
  };

  const todayAlarms = alarms.filter((alarm) => {
    const today = new Date().getDay();
    return alarm.active && alarm.days_of_week.includes(today);
  });

  const formatAlarmTime = (time: string) => {
    const [hours, minutes] = time.split(':').map(Number);
    const date = new Date();
    date.setHours(hours, minutes);
    return format(date, 'h:mm a');
  };

  const getLast7Days = () => {
    const days = [];
    for (let i = 6; i >= 0; i--) {
      days.push(subDays(new Date(), i));
    }
    return days;
  };

  return (
    <ScrollView
      style={styles.container}
      contentContainerStyle={styles.content}
      refreshControl={
        <RefreshControl
          refreshing={isLoading}
          onRefresh={onRefresh}
          tintColor={COLORS.primary}
        />
      }
    >
      {/* Streak Card */}
      <View style={styles.streakCard}>
        <View style={styles.streakHeader}>
          <Ionicons name="flame" size={48} color={COLORS.warning} />
          <View style={styles.streakInfo}>
            <Text style={styles.streakNumber}>{stats?.current_streak || 0}</Text>
            <Text style={styles.streakLabel}>day streak</Text>
          </View>
        </View>
        <Text style={styles.streakSubtext}>
          {stats?.current_streak === 0
            ? 'Wake up on time to start your streak!'
            : `Keep it going! Longest: ${stats?.longest_streak || 0} days`}
        </Text>
      </View>

      {/* Today's Alarms */}
      <View style={styles.section}>
        <Text style={styles.sectionTitle}>Today's Alarms</Text>
        {todayAlarms.length === 0 ? (
          <View style={styles.emptyCard}>
            <Ionicons name="alarm-outline" size={32} color={COLORS.textSecondary} />
            <Text style={styles.emptyText}>No alarms set for today</Text>
            <TouchableOpacity
              style={styles.addButton}
              onPress={() => navigation.navigate('Alarms')}
            >
              <Text style={styles.addButtonText}>Add Alarm</Text>
            </TouchableOpacity>
          </View>
        ) : (
          todayAlarms.map((alarm) => (
            <TouchableOpacity
              key={alarm.id}
              style={styles.alarmCard}
              onPress={() => navigation.navigate('Alarms')}
            >
              <View style={styles.alarmInfo}>
                <Text style={styles.alarmTime}>{formatAlarmTime(alarm.alarm_time)}</Text>
                <Text style={styles.alarmPenalty}>
                  Snooze = ${alarm.penalty_amount.toFixed(2)}
                </Text>
              </View>
              <View style={styles.alarmStatus}>
                <Ionicons
                  name={alarm.active ? 'checkmark-circle' : 'ellipse-outline'}
                  size={24}
                  color={alarm.active ? COLORS.success : COLORS.textSecondary}
                />
              </View>
            </TouchableOpacity>
          ))
        )}
      </View>

      {/* Weekly View */}
      <View style={styles.section}>
        <Text style={styles.sectionTitle}>This Week</Text>
        <View style={styles.weekView}>
          {getLast7Days().map((date, index) => {
            const isToday = isSameDay(date, new Date());
            return (
              <View
                key={index}
                style={[styles.dayColumn, isToday && styles.dayColumnToday]}
              >
                <Text style={[styles.dayLabel, isToday && styles.dayLabelToday]}>
                  {format(date, 'EEE')}
                </Text>
                <View
                  style={[
                    styles.dayIndicator,
                    isToday ? styles.dayIndicatorToday : styles.dayIndicatorPast,
                  ]}
                >
                  <Text style={styles.dayDate}>{format(date, 'd')}</Text>
                </View>
              </View>
            );
          })}
        </View>
      </View>

      {/* Stats */}
      <View style={styles.section}>
        <Text style={styles.sectionTitle}>Your Stats</Text>
        <View style={styles.statsGrid}>
          <View style={styles.statCard}>
            <Text style={styles.statValue}>{stats?.total_wake_ups || 0}</Text>
            <Text style={styles.statLabel}>Wake Ups</Text>
          </View>
          <View style={styles.statCard}>
            <Text style={styles.statValue}>{stats?.total_snoozes || 0}</Text>
            <Text style={styles.statLabel}>Snoozes</Text>
          </View>
          <View style={styles.statCard}>
            <Text style={[styles.statValue, { color: COLORS.secondary }]}>
              ${(stats?.total_charged || 0).toFixed(2)}
            </Text>
            <Text style={styles.statLabel}>Total Charged</Text>
          </View>
          <View style={styles.statCard}>
            <Text style={[styles.statValue, { color: COLORS.warning }]}>
              {stats?.longest_streak || 0}
            </Text>
            <Text style={styles.statLabel}>Best Streak</Text>
          </View>
        </View>
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  content: {
    padding: 16,
    paddingBottom: 32,
  },
  streakCard: {
    backgroundColor: COLORS.card,
    borderRadius: 16,
    padding: 24,
    marginBottom: 24,
  },
  streakHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
    marginBottom: 12,
  },
  streakInfo: {
    flexDirection: 'row',
    alignItems: 'baseline',
    gap: 8,
  },
  streakNumber: {
    fontSize: 56,
    fontWeight: 'bold',
    color: COLORS.text,
  },
  streakLabel: {
    fontSize: 18,
    color: COLORS.textSecondary,
  },
  streakSubtext: {
    fontSize: 14,
    color: COLORS.textSecondary,
  },
  section: {
    marginBottom: 24,
  },
  sectionTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: COLORS.text,
    marginBottom: 12,
  },
  emptyCard: {
    backgroundColor: COLORS.card,
    borderRadius: 12,
    padding: 32,
    alignItems: 'center',
    gap: 12,
  },
  emptyText: {
    fontSize: 15,
    color: COLORS.textSecondary,
  },
  addButton: {
    backgroundColor: COLORS.primary,
    paddingHorizontal: 20,
    paddingVertical: 10,
    borderRadius: 8,
    marginTop: 8,
  },
  addButtonText: {
    color: COLORS.text,
    fontWeight: '600',
  },
  alarmCard: {
    backgroundColor: COLORS.card,
    borderRadius: 12,
    padding: 16,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 8,
  },
  alarmInfo: {
    gap: 4,
  },
  alarmTime: {
    fontSize: 24,
    fontWeight: '600',
    color: COLORS.text,
  },
  alarmPenalty: {
    fontSize: 14,
    color: COLORS.secondary,
  },
  alarmStatus: {},
  weekView: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    backgroundColor: COLORS.card,
    borderRadius: 12,
    padding: 16,
  },
  dayColumn: {
    alignItems: 'center',
    gap: 8,
  },
  dayColumnToday: {},
  dayLabel: {
    fontSize: 12,
    color: COLORS.textSecondary,
    fontWeight: '500',
  },
  dayLabelToday: {
    color: COLORS.primary,
  },
  dayIndicator: {
    width: 36,
    height: 36,
    borderRadius: 18,
    alignItems: 'center',
    justifyContent: 'center',
  },
  dayIndicatorToday: {
    backgroundColor: COLORS.primary,
  },
  dayIndicatorPast: {
    backgroundColor: COLORS.surface,
  },
  dayDate: {
    fontSize: 14,
    fontWeight: '600',
    color: COLORS.text,
  },
  statsGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 12,
  },
  statCard: {
    flex: 1,
    minWidth: '45%',
    backgroundColor: COLORS.card,
    borderRadius: 12,
    padding: 16,
    alignItems: 'center',
  },
  statValue: {
    fontSize: 28,
    fontWeight: 'bold',
    color: COLORS.text,
    marginBottom: 4,
  },
  statLabel: {
    fontSize: 13,
    color: COLORS.textSecondary,
  },
});
