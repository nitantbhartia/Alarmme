import React, { useEffect, useState } from 'react';
import {
  View,
  Text,
  StyleSheet,
  FlatList,
  TouchableOpacity,
  Switch,
  Alert,
  Modal,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { MainTabScreenProps } from '../navigation/types';
import { useAlarmStore } from '../stores/alarmStore';
import { Alarm } from '../types';
import { COLORS, DAYS_OF_WEEK } from '../utils/constants';
import { format } from 'date-fns';

type Props = MainTabScreenProps<'Alarms'>;

export function AlarmsScreen({ navigation }: Props) {
  const { alarms, isLoading, loadAlarms, toggleAlarm, deleteAlarm } = useAlarmStore();
  const [selectedAlarm, setSelectedAlarm] = useState<Alarm | null>(null);
  const [showModal, setShowModal] = useState(false);

  useEffect(() => {
    loadAlarms();
  }, []);

  const formatAlarmTime = (time: string) => {
    const [hours, minutes] = time.split(':').map(Number);
    const date = new Date();
    date.setHours(hours, minutes);
    return format(date, 'h:mm a');
  };

  const formatDays = (days: number[]) => {
    if (days.length === 7) return 'Every day';
    if (days.length === 5 && !days.includes(0) && !days.includes(6)) {
      return 'Weekdays';
    }
    if (days.length === 2 && days.includes(0) && days.includes(6)) {
      return 'Weekends';
    }
    return days.map((d) => DAYS_OF_WEEK[d].short).join(', ');
  };

  const handleToggle = async (alarm: Alarm) => {
    try {
      await toggleAlarm(alarm.id);
    } catch (error: any) {
      Alert.alert('Error', error.message);
    }
  };

  const handleDelete = (alarm: Alarm) => {
    Alert.alert('Delete Alarm', 'Are you sure you want to delete this alarm?', [
      { text: 'Cancel', style: 'cancel' },
      {
        text: 'Delete',
        style: 'destructive',
        onPress: async () => {
          try {
            await deleteAlarm(alarm.id);
            setShowModal(false);
          } catch (error: any) {
            Alert.alert('Error', error.message);
          }
        },
      },
    ]);
  };

  const renderAlarm = ({ item }: { item: Alarm }) => (
    <TouchableOpacity
      style={[styles.alarmCard, !item.active && styles.alarmCardInactive]}
      onPress={() => {
        setSelectedAlarm(item);
        setShowModal(true);
      }}
    >
      <View style={styles.alarmMain}>
        <Text style={[styles.alarmTime, !item.active && styles.textInactive]}>
          {formatAlarmTime(item.alarm_time)}
        </Text>
        <Text style={[styles.alarmDays, !item.active && styles.textInactive]}>
          {formatDays(item.days_of_week)}
        </Text>
        <View style={styles.penaltyRow}>
          <Ionicons
            name="cash-outline"
            size={16}
            color={item.active ? COLORS.secondary : COLORS.textSecondary}
          />
          <Text style={[styles.penaltyText, !item.active && styles.textInactive]}>
            ${item.penalty_amount.toFixed(2)} per snooze
          </Text>
        </View>
      </View>
      <Switch
        value={item.active}
        onValueChange={() => handleToggle(item)}
        trackColor={{ false: COLORS.border, true: COLORS.primary }}
        thumbColor={COLORS.text}
      />
    </TouchableOpacity>
  );

  return (
    <View style={styles.container}>
      <FlatList
        data={alarms}
        renderItem={renderAlarm}
        keyExtractor={(item) => item.id}
        contentContainerStyle={styles.list}
        ListEmptyComponent={
          <View style={styles.empty}>
            <Ionicons name="alarm-outline" size={64} color={COLORS.textSecondary} />
            <Text style={styles.emptyTitle}>No Alarms Yet</Text>
            <Text style={styles.emptyText}>
              Create your first alarm to start building your wake-up habit
            </Text>
          </View>
        }
        refreshing={isLoading}
        onRefresh={loadAlarms}
      />

      <TouchableOpacity
        style={styles.fab}
        onPress={() => {
          // Navigate to create alarm screen
          // For now, we'll show an alert
          Alert.alert('Create Alarm', 'This would open the alarm creation screen');
        }}
      >
        <Ionicons name="add" size={28} color={COLORS.text} />
      </TouchableOpacity>

      <Modal
        visible={showModal}
        transparent
        animationType="slide"
        onRequestClose={() => setShowModal(false)}
      >
        <TouchableOpacity
          style={styles.modalOverlay}
          activeOpacity={1}
          onPress={() => setShowModal(false)}
        >
          <View style={styles.modalContent}>
            {selectedAlarm && (
              <>
                <Text style={styles.modalTitle}>
                  {formatAlarmTime(selectedAlarm.alarm_time)}
                </Text>
                <Text style={styles.modalSubtitle}>
                  {formatDays(selectedAlarm.days_of_week)}
                </Text>

                <View style={styles.modalInfo}>
                  <View style={styles.modalInfoRow}>
                    <Text style={styles.modalLabel}>Penalty Amount</Text>
                    <Text style={styles.modalValue}>
                      ${selectedAlarm.penalty_amount.toFixed(2)}
                    </Text>
                  </View>
                  <View style={styles.modalInfoRow}>
                    <Text style={styles.modalLabel}>Penalty Goes To</Text>
                    <Text style={styles.modalValue}>
                      {selectedAlarm.destination_type === 'charity'
                        ? selectedAlarm.destination_id
                        : 'Penalty Pot'}
                    </Text>
                  </View>
                </View>

                <View style={styles.modalActions}>
                  <TouchableOpacity
                    style={styles.modalButton}
                    onPress={() => setShowModal(false)}
                  >
                    <Ionicons name="pencil" size={20} color={COLORS.primary} />
                    <Text style={styles.modalButtonText}>Edit</Text>
                  </TouchableOpacity>

                  <TouchableOpacity
                    style={[styles.modalButton, styles.modalButtonDanger]}
                    onPress={() => handleDelete(selectedAlarm)}
                  >
                    <Ionicons name="trash" size={20} color={COLORS.error} />
                    <Text style={[styles.modalButtonText, styles.modalButtonTextDanger]}>
                      Delete
                    </Text>
                  </TouchableOpacity>
                </View>
              </>
            )}
          </View>
        </TouchableOpacity>
      </Modal>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  list: {
    padding: 16,
    paddingBottom: 100,
  },
  alarmCard: {
    backgroundColor: COLORS.card,
    borderRadius: 12,
    padding: 16,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 12,
  },
  alarmCardInactive: {
    opacity: 0.6,
  },
  alarmMain: {
    flex: 1,
  },
  alarmTime: {
    fontSize: 32,
    fontWeight: '300',
    color: COLORS.text,
    marginBottom: 4,
  },
  alarmDays: {
    fontSize: 14,
    color: COLORS.textSecondary,
    marginBottom: 8,
  },
  penaltyRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  penaltyText: {
    fontSize: 13,
    color: COLORS.secondary,
  },
  textInactive: {
    color: COLORS.textSecondary,
  },
  empty: {
    alignItems: 'center',
    paddingTop: 80,
    gap: 12,
  },
  emptyTitle: {
    fontSize: 20,
    fontWeight: '600',
    color: COLORS.text,
    marginTop: 8,
  },
  emptyText: {
    fontSize: 15,
    color: COLORS.textSecondary,
    textAlign: 'center',
    paddingHorizontal: 32,
  },
  fab: {
    position: 'absolute',
    bottom: 24,
    right: 24,
    width: 56,
    height: 56,
    borderRadius: 28,
    backgroundColor: COLORS.primary,
    alignItems: 'center',
    justifyContent: 'center',
    elevation: 4,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.25,
    shadowRadius: 4,
  },
  modalOverlay: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.5)',
    justifyContent: 'flex-end',
  },
  modalContent: {
    backgroundColor: COLORS.card,
    borderTopLeftRadius: 24,
    borderTopRightRadius: 24,
    padding: 24,
  },
  modalTitle: {
    fontSize: 32,
    fontWeight: '300',
    color: COLORS.text,
    textAlign: 'center',
  },
  modalSubtitle: {
    fontSize: 16,
    color: COLORS.textSecondary,
    textAlign: 'center',
    marginBottom: 24,
  },
  modalInfo: {
    backgroundColor: COLORS.surface,
    borderRadius: 12,
    padding: 16,
    gap: 12,
    marginBottom: 24,
  },
  modalInfoRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
  },
  modalLabel: {
    fontSize: 14,
    color: COLORS.textSecondary,
  },
  modalValue: {
    fontSize: 14,
    color: COLORS.text,
    fontWeight: '500',
  },
  modalActions: {
    flexDirection: 'row',
    gap: 12,
  },
  modalButton: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
    paddingVertical: 14,
    borderRadius: 12,
    backgroundColor: COLORS.surface,
  },
  modalButtonDanger: {
    backgroundColor: 'rgba(244, 67, 54, 0.1)',
  },
  modalButtonText: {
    fontSize: 16,
    fontWeight: '500',
    color: COLORS.primary,
  },
  modalButtonTextDanger: {
    color: COLORS.error,
  },
});
