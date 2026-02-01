import React, { useState, useEffect } from 'react';
import {
  View,
  Text,
  StyleSheet,
  TouchableOpacity,
  Alert,
  Vibration,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { RootStackScreenProps } from '../navigation/types';
import { useAlarmStore } from '../stores/alarmStore';
import { COLORS, SNOOZE_DURATIONS } from '../utils/constants';
import { format } from 'date-fns';

type Props = RootStackScreenProps<'AlarmFiring'>;

export function AlarmFiringScreen({ route, navigation }: Props) {
  const { alarmId } = route.params;
  const { alarms, stats, recordSnooze, recordWakeUp } = useAlarmStore();
  const [currentTime, setCurrentTime] = useState(new Date());
  const [isProcessing, setIsProcessing] = useState(false);
  const [showSnoozeOptions, setShowSnoozeOptions] = useState(false);

  const alarm = alarms.find((a) => a.id === alarmId);

  useEffect(() => {
    const interval = setInterval(() => {
      setCurrentTime(new Date());
    }, 1000);

    // Vibrate pattern
    const vibrationPattern = [0, 500, 200, 500, 200, 500];
    Vibration.vibrate(vibrationPattern, true);

    return () => {
      clearInterval(interval);
      Vibration.cancel();
    };
  }, []);

  const handleWakeUp = async () => {
    if (!alarm) return;

    setIsProcessing(true);
    try {
      const result = await recordWakeUp(alarmId);
      Vibration.cancel();
      Alert.alert(
        "You're Awake! 🎉",
        `${result.message}\nStreak: ${result.streak} day${result.streak !== 1 ? 's' : ''}`,
        [{ text: 'Great!', onPress: () => navigation.goBack() }]
      );
    } catch (error: any) {
      Alert.alert('Error', error.message);
    } finally {
      setIsProcessing(false);
    }
  };

  const handleSnooze = async (duration: number) => {
    if (!alarm) return;

    setIsProcessing(true);
    try {
      await recordSnooze(alarmId, duration);
      Vibration.cancel();
      Alert.alert(
        'Snooze Charged 💸',
        `$${alarm.penalty_amount.toFixed(2)} charged. Get up in ${duration} minutes!`,
        [{ text: 'OK', onPress: () => navigation.goBack() }]
      );
    } catch (error: any) {
      Alert.alert('Error', error.message);
      setIsProcessing(false);
    }
  };

  if (!alarm) {
    return (
      <View style={styles.container}>
        <Text style={styles.errorText}>Alarm not found</Text>
        <TouchableOpacity style={styles.button} onPress={() => navigation.goBack()}>
          <Text style={styles.buttonText}>Go Back</Text>
        </TouchableOpacity>
      </View>
    );
  }

  return (
    <View style={styles.container}>
      <View style={styles.timeContainer}>
        <Text style={styles.timeText}>{format(currentTime, 'h:mm')}</Text>
        <Text style={styles.periodText}>{format(currentTime, 'a')}</Text>
      </View>

      <Text style={styles.dateText}>{format(currentTime, 'EEEE, MMMM d')}</Text>

      {stats && stats.current_streak > 0 && (
        <View style={styles.streakBadge}>
          <Ionicons name="flame" size={20} color={COLORS.warning} />
          <Text style={styles.streakText}>Day {stats.current_streak} streak</Text>
        </View>
      )}

      <View style={styles.penaltyInfo}>
        <Text style={styles.penaltyLabel}>Snooze penalty:</Text>
        <Text style={styles.penaltyAmount}>${alarm.penalty_amount.toFixed(2)}</Text>
      </View>

      <View style={styles.buttonsContainer}>
        <TouchableOpacity
          style={[styles.wakeUpButton, isProcessing && styles.buttonDisabled]}
          onPress={handleWakeUp}
          disabled={isProcessing}
        >
          <Ionicons name="sunny" size={32} color={COLORS.text} />
          <Text style={styles.wakeUpButtonText}>I'm Awake!</Text>
        </TouchableOpacity>

        {showSnoozeOptions ? (
          <View style={styles.snoozeOptions}>
            {SNOOZE_DURATIONS.map((option) => (
              <TouchableOpacity
                key={option.value}
                style={[styles.snoozeOption, isProcessing && styles.buttonDisabled]}
                onPress={() => handleSnooze(option.value)}
                disabled={isProcessing}
              >
                <Text style={styles.snoozeOptionText}>{option.label}</Text>
                <Text style={styles.snoozeCost}>
                  -${alarm.penalty_amount.toFixed(2)}
                </Text>
              </TouchableOpacity>
            ))}
            <TouchableOpacity
              style={styles.cancelSnooze}
              onPress={() => setShowSnoozeOptions(false)}
            >
              <Text style={styles.cancelSnoozeText}>Cancel</Text>
            </TouchableOpacity>
          </View>
        ) : (
          <TouchableOpacity
            style={[styles.snoozeButton, isProcessing && styles.buttonDisabled]}
            onPress={() => setShowSnoozeOptions(true)}
            disabled={isProcessing}
          >
            <Ionicons name="time" size={24} color={COLORS.secondary} />
            <Text style={styles.snoozeButtonText}>
              I need more time... (${alarm.penalty_amount.toFixed(2)})
            </Text>
          </TouchableOpacity>
        )}
      </View>

      <Text style={styles.warningText}>
        ⚠️ Snoozing will reset your streak and charge your card
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
    alignItems: 'center',
    justifyContent: 'center',
    padding: 24,
  },
  timeContainer: {
    flexDirection: 'row',
    alignItems: 'baseline',
  },
  timeText: {
    fontSize: 96,
    fontWeight: '200',
    color: COLORS.text,
  },
  periodText: {
    fontSize: 32,
    fontWeight: '300',
    color: COLORS.textSecondary,
    marginLeft: 8,
  },
  dateText: {
    fontSize: 18,
    color: COLORS.textSecondary,
    marginTop: 8,
    marginBottom: 32,
  },
  streakBadge: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: COLORS.card,
    paddingHorizontal: 16,
    paddingVertical: 8,
    borderRadius: 20,
    gap: 6,
    marginBottom: 24,
  },
  streakText: {
    fontSize: 16,
    color: COLORS.warning,
    fontWeight: '600',
  },
  penaltyInfo: {
    alignItems: 'center',
    marginBottom: 48,
  },
  penaltyLabel: {
    fontSize: 14,
    color: COLORS.textSecondary,
  },
  penaltyAmount: {
    fontSize: 24,
    fontWeight: 'bold',
    color: COLORS.secondary,
  },
  buttonsContainer: {
    width: '100%',
    gap: 16,
  },
  wakeUpButton: {
    backgroundColor: COLORS.success,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 20,
    borderRadius: 16,
    gap: 12,
  },
  wakeUpButtonText: {
    fontSize: 24,
    fontWeight: 'bold',
    color: COLORS.text,
  },
  snoozeButton: {
    backgroundColor: COLORS.card,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 16,
    borderRadius: 12,
    gap: 8,
    borderWidth: 1,
    borderColor: COLORS.secondary,
  },
  snoozeButtonText: {
    fontSize: 16,
    color: COLORS.secondary,
  },
  snoozeOptions: {
    gap: 8,
  },
  snoozeOption: {
    backgroundColor: COLORS.card,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: 16,
    paddingHorizontal: 20,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: COLORS.secondary,
  },
  snoozeOptionText: {
    fontSize: 16,
    color: COLORS.text,
    fontWeight: '500',
  },
  snoozeCost: {
    fontSize: 16,
    color: COLORS.secondary,
    fontWeight: '600',
  },
  cancelSnooze: {
    paddingVertical: 12,
    alignItems: 'center',
  },
  cancelSnoozeText: {
    fontSize: 16,
    color: COLORS.textSecondary,
  },
  buttonDisabled: {
    opacity: 0.6,
  },
  warningText: {
    marginTop: 32,
    fontSize: 13,
    color: COLORS.textSecondary,
    textAlign: 'center',
  },
  errorText: {
    fontSize: 18,
    color: COLORS.error,
    marginBottom: 24,
  },
  button: {
    backgroundColor: COLORS.primary,
    paddingVertical: 16,
    paddingHorizontal: 32,
    borderRadius: 12,
  },
  buttonText: {
    color: COLORS.text,
    fontSize: 16,
    fontWeight: '600',
  },
});
