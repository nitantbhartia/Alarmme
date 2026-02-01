import React, { useState, useEffect } from 'react';
import {
  View,
  Text,
  StyleSheet,
  TouchableOpacity,
  Alert,
  ScrollView,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { AuthStackScreenProps } from '../navigation/types';
import { useAlarmStore } from '../stores/alarmStore';
import { useAuthStore } from '../stores/authStore';
import { api } from '../services/api';
import { Charity, DestinationType } from '../types';
import { COLORS, DAYS_OF_WEEK, PENALTY_AMOUNTS } from '../utils/constants';

type Props = AuthStackScreenProps<'AlarmSetup'>;

export function AlarmSetupScreen({ navigation }: Props) {
  const [hours, setHours] = useState(6);
  const [minutes, setMinutes] = useState(0);
  const [penaltyAmount, setPenaltyAmount] = useState(2);
  const [destinationType, setDestinationType] = useState<DestinationType>('charity');
  const [selectedCharity, setSelectedCharity] = useState<string>('red-cross');
  const [selectedDays, setSelectedDays] = useState([1, 2, 3, 4, 5]);
  const [charities, setCharities] = useState<Charity[]>([]);
  const [isLoading, setIsLoading] = useState(false);

  const { createAlarm } = useAlarmStore();
  const { loadUser } = useAuthStore();

  useEffect(() => {
    loadCharities();
  }, []);

  const loadCharities = async () => {
    try {
      const data = await api.getCharities();
      setCharities(data);
    } catch (error) {
      console.error('Failed to load charities:', error);
    }
  };

  const toggleDay = (dayId: number) => {
    setSelectedDays((prev) =>
      prev.includes(dayId)
        ? prev.filter((d) => d !== dayId)
        : [...prev, dayId].sort()
    );
  };

  const formatTime = () => {
    const h = hours % 12 || 12;
    const period = hours < 12 ? 'AM' : 'PM';
    return `${h}:${minutes.toString().padStart(2, '0')} ${period}`;
  };

  const adjustTime = (type: 'hours' | 'minutes', delta: number) => {
    if (type === 'hours') {
      setHours((prev) => (prev + delta + 24) % 24);
    } else {
      setMinutes((prev) => (prev + delta + 60) % 60);
    }
  };

  const handleCreateAlarm = async () => {
    if (selectedDays.length === 0) {
      Alert.alert('Error', 'Please select at least one day');
      return;
    }

    setIsLoading(true);
    try {
      const alarmTime = `${hours.toString().padStart(2, '0')}:${minutes
        .toString()
        .padStart(2, '0')}`;

      await createAlarm({
        alarm_time: alarmTime,
        penalty_amount: penaltyAmount,
        destination_type: destinationType,
        destination_id:
          destinationType === 'charity' ? selectedCharity : 'penalty_pot',
        days_of_week: selectedDays,
      });

      await loadUser();

      Alert.alert(
        'Alarm Created!',
        `Your alarm is set for ${formatTime()}. Snooze costs $${penaltyAmount}.`,
        [{ text: 'Let\'s Go!' }]
      );
    } catch (error: any) {
      Alert.alert('Error', error.message);
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <ScrollView style={styles.container} contentContainerStyle={styles.content}>
      <Text style={styles.sectionTitle}>Wake-up Time</Text>
      <View style={styles.timeContainer}>
        <View style={styles.timeColumn}>
          <TouchableOpacity
            style={styles.timeButton}
            onPress={() => adjustTime('hours', 1)}
          >
            <Ionicons name="chevron-up" size={28} color={COLORS.text} />
          </TouchableOpacity>
          <Text style={styles.timeValue}>
            {(hours % 12 || 12).toString().padStart(2, '0')}
          </Text>
          <TouchableOpacity
            style={styles.timeButton}
            onPress={() => adjustTime('hours', -1)}
          >
            <Ionicons name="chevron-down" size={28} color={COLORS.text} />
          </TouchableOpacity>
        </View>

        <Text style={styles.timeSeparator}>:</Text>

        <View style={styles.timeColumn}>
          <TouchableOpacity
            style={styles.timeButton}
            onPress={() => adjustTime('minutes', 5)}
          >
            <Ionicons name="chevron-up" size={28} color={COLORS.text} />
          </TouchableOpacity>
          <Text style={styles.timeValue}>
            {minutes.toString().padStart(2, '0')}
          </Text>
          <TouchableOpacity
            style={styles.timeButton}
            onPress={() => adjustTime('minutes', -5)}
          >
            <Ionicons name="chevron-down" size={28} color={COLORS.text} />
          </TouchableOpacity>
        </View>

        <TouchableOpacity
          style={styles.periodButton}
          onPress={() => setHours((prev) => (prev + 12) % 24)}
        >
          <Text style={styles.periodText}>{hours < 12 ? 'AM' : 'PM'}</Text>
        </TouchableOpacity>
      </View>

      <Text style={styles.sectionTitle}>Repeat</Text>
      <View style={styles.daysContainer}>
        {DAYS_OF_WEEK.map((day) => (
          <TouchableOpacity
            key={day.id}
            style={[
              styles.dayButton,
              selectedDays.includes(day.id) && styles.dayButtonSelected,
            ]}
            onPress={() => toggleDay(day.id)}
          >
            <Text
              style={[
                styles.dayButtonText,
                selectedDays.includes(day.id) && styles.dayButtonTextSelected,
              ]}
            >
              {day.short}
            </Text>
          </TouchableOpacity>
        ))}
      </View>

      <Text style={styles.sectionTitle}>Snooze Penalty</Text>
      <View style={styles.penaltyContainer}>
        {PENALTY_AMOUNTS.map((amount) => (
          <TouchableOpacity
            key={amount.value}
            style={[
              styles.penaltyButton,
              penaltyAmount === amount.value && styles.penaltyButtonSelected,
            ]}
            onPress={() => setPenaltyAmount(amount.value)}
          >
            <Text
              style={[
                styles.penaltyButtonText,
                penaltyAmount === amount.value && styles.penaltyButtonTextSelected,
              ]}
            >
              {amount.label}
            </Text>
          </TouchableOpacity>
        ))}
      </View>

      <Text style={styles.sectionTitle}>Penalty Goes To</Text>
      <View style={styles.destinationContainer}>
        <TouchableOpacity
          style={[
            styles.destinationOption,
            destinationType === 'charity' && styles.destinationOptionSelected,
          ]}
          onPress={() => setDestinationType('charity')}
        >
          <Ionicons
            name="heart"
            size={24}
            color={destinationType === 'charity' ? COLORS.primary : COLORS.textSecondary}
          />
          <Text
            style={[
              styles.destinationText,
              destinationType === 'charity' && styles.destinationTextSelected,
            ]}
          >
            Charity
          </Text>
        </TouchableOpacity>

        <TouchableOpacity
          style={[
            styles.destinationOption,
            destinationType === 'penalty_pot' && styles.destinationOptionSelected,
          ]}
          onPress={() => setDestinationType('penalty_pot')}
        >
          <Ionicons
            name="wallet"
            size={24}
            color={
              destinationType === 'penalty_pot' ? COLORS.primary : COLORS.textSecondary
            }
          />
          <Text
            style={[
              styles.destinationText,
              destinationType === 'penalty_pot' && styles.destinationTextSelected,
            ]}
          >
            Penalty Pot
          </Text>
        </TouchableOpacity>
      </View>

      {destinationType === 'charity' && (
        <View style={styles.charityList}>
          {charities.map((charity) => (
            <TouchableOpacity
              key={charity.id}
              style={[
                styles.charityOption,
                selectedCharity === charity.id && styles.charityOptionSelected,
              ]}
              onPress={() => setSelectedCharity(charity.id)}
            >
              <Text
                style={[
                  styles.charityName,
                  selectedCharity === charity.id && styles.charityNameSelected,
                ]}
              >
                {charity.name}
              </Text>
              {selectedCharity === charity.id && (
                <Ionicons name="checkmark" size={20} color={COLORS.primary} />
              )}
            </TouchableOpacity>
          ))}
        </View>
      )}

      <TouchableOpacity
        style={[styles.createButton, isLoading && styles.createButtonDisabled]}
        onPress={handleCreateAlarm}
        disabled={isLoading}
      >
        <Text style={styles.createButtonText}>
          {isLoading ? 'Creating...' : 'Create Alarm'}
        </Text>
      </TouchableOpacity>

      <Text style={styles.summary}>
        Snooze = ${penaltyAmount} to{' '}
        {destinationType === 'charity'
          ? charities.find((c) => c.id === selectedCharity)?.name || 'Charity'
          : 'your Penalty Pot'}
      </Text>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  content: {
    padding: 24,
    paddingBottom: 48,
  },
  sectionTitle: {
    fontSize: 16,
    fontWeight: '600',
    color: COLORS.text,
    marginBottom: 16,
    marginTop: 24,
  },
  timeContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
  },
  timeColumn: {
    alignItems: 'center',
  },
  timeButton: {
    padding: 8,
  },
  timeValue: {
    fontSize: 48,
    fontWeight: 'bold',
    color: COLORS.text,
    width: 80,
    textAlign: 'center',
  },
  timeSeparator: {
    fontSize: 48,
    fontWeight: 'bold',
    color: COLORS.text,
  },
  periodButton: {
    backgroundColor: COLORS.card,
    paddingHorizontal: 16,
    paddingVertical: 12,
    borderRadius: 8,
    marginLeft: 16,
  },
  periodText: {
    fontSize: 18,
    fontWeight: '600',
    color: COLORS.primary,
  },
  daysContainer: {
    flexDirection: 'row',
    justifyContent: 'space-between',
  },
  dayButton: {
    width: 40,
    height: 40,
    borderRadius: 20,
    backgroundColor: COLORS.card,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  dayButtonSelected: {
    backgroundColor: COLORS.primary,
    borderColor: COLORS.primary,
  },
  dayButtonText: {
    fontSize: 14,
    fontWeight: '600',
    color: COLORS.textSecondary,
  },
  dayButtonTextSelected: {
    color: COLORS.text,
  },
  penaltyContainer: {
    flexDirection: 'row',
    gap: 12,
  },
  penaltyButton: {
    flex: 1,
    paddingVertical: 16,
    borderRadius: 12,
    backgroundColor: COLORS.card,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  penaltyButtonSelected: {
    backgroundColor: COLORS.primary,
    borderColor: COLORS.primary,
  },
  penaltyButtonText: {
    fontSize: 18,
    fontWeight: '600',
    color: COLORS.textSecondary,
  },
  penaltyButtonTextSelected: {
    color: COLORS.text,
  },
  destinationContainer: {
    flexDirection: 'row',
    gap: 12,
  },
  destinationOption: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
    paddingVertical: 16,
    borderRadius: 12,
    backgroundColor: COLORS.card,
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  destinationOptionSelected: {
    borderColor: COLORS.primary,
  },
  destinationText: {
    fontSize: 16,
    fontWeight: '600',
    color: COLORS.textSecondary,
  },
  destinationTextSelected: {
    color: COLORS.text,
  },
  charityList: {
    marginTop: 16,
    gap: 8,
  },
  charityOption: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    padding: 16,
    borderRadius: 12,
    backgroundColor: COLORS.card,
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  charityOptionSelected: {
    borderColor: COLORS.primary,
  },
  charityName: {
    fontSize: 15,
    color: COLORS.textSecondary,
  },
  charityNameSelected: {
    color: COLORS.text,
    fontWeight: '500',
  },
  createButton: {
    backgroundColor: COLORS.primary,
    paddingVertical: 18,
    borderRadius: 12,
    alignItems: 'center',
    marginTop: 32,
  },
  createButtonDisabled: {
    opacity: 0.6,
  },
  createButtonText: {
    color: COLORS.text,
    fontSize: 18,
    fontWeight: '600',
  },
  summary: {
    marginTop: 16,
    fontSize: 14,
    color: COLORS.textSecondary,
    textAlign: 'center',
  },
});
