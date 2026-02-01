import React, { useEffect, useState } from 'react';
import {
  View,
  Text,
  StyleSheet,
  ScrollView,
  TouchableOpacity,
  Alert,
  Switch,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { MainTabScreenProps } from '../navigation/types';
import { useAuthStore } from '../stores/authStore';
import { api } from '../services/api';
import { PaymentMethod } from '../types';
import { COLORS } from '../utils/constants';

type Props = MainTabScreenProps<'Settings'>;

export function SettingsScreen(_props: Props) {
  const { user, logout, updateUser } = useAuthStore();
  const [paymentMethods, setPaymentMethods] = useState<PaymentMethod[]>([]);
  const [notificationsEnabled, setNotificationsEnabled] = useState(true);

  useEffect(() => {
    loadPaymentMethods();
  }, []);

  const loadPaymentMethods = async () => {
    try {
      const methods = await api.getPaymentMethods();
      setPaymentMethods(methods);
    } catch (error) {
      console.error('Failed to load payment methods:', error);
    }
  };

  const handleLogout = () => {
    Alert.alert('Log Out', 'Are you sure you want to log out?', [
      { text: 'Cancel', style: 'cancel' },
      { text: 'Log Out', style: 'destructive', onPress: logout },
    ]);
  };

  const handleDeleteAccount = () => {
    Alert.alert(
      'Delete Account',
      'This action cannot be undone. All your data will be permanently deleted.',
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Delete Account',
          style: 'destructive',
          onPress: () => {
            Alert.alert('Coming Soon', 'Account deletion will be available in a future update.');
          },
        },
      ]
    );
  };

  const getCardIcon = (brand: string) => {
    switch (brand?.toLowerCase()) {
      case 'visa':
        return 'card';
      case 'mastercard':
        return 'card';
      default:
        return 'card-outline';
    }
  };

  return (
    <ScrollView style={styles.container} contentContainerStyle={styles.content}>
      {/* Account Section */}
      <View style={styles.section}>
        <Text style={styles.sectionTitle}>Account</Text>
        <View style={styles.card}>
          <View style={styles.row}>
            <Ionicons name="mail-outline" size={20} color={COLORS.textSecondary} />
            <View style={styles.rowContent}>
              <Text style={styles.rowLabel}>Email</Text>
              <Text style={styles.rowValue}>{user?.email}</Text>
            </View>
          </View>
          <View style={styles.divider} />
          <View style={styles.row}>
            <Ionicons name="globe-outline" size={20} color={COLORS.textSecondary} />
            <View style={styles.rowContent}>
              <Text style={styles.rowLabel}>Timezone</Text>
              <Text style={styles.rowValue}>{user?.timezone || 'UTC'}</Text>
            </View>
          </View>
        </View>
      </View>

      {/* Payment Section */}
      <View style={styles.section}>
        <Text style={styles.sectionTitle}>Payment</Text>
        <View style={styles.card}>
          {paymentMethods.length === 0 ? (
            <TouchableOpacity style={styles.row}>
              <Ionicons name="add-circle-outline" size={20} color={COLORS.primary} />
              <View style={styles.rowContent}>
                <Text style={[styles.rowLabel, { color: COLORS.primary }]}>
                  Add Payment Method
                </Text>
              </View>
              <Ionicons name="chevron-forward" size={20} color={COLORS.textSecondary} />
            </TouchableOpacity>
          ) : (
            paymentMethods.map((method, index) => (
              <React.Fragment key={method.id}>
                {index > 0 && <View style={styles.divider} />}
                <View style={styles.row}>
                  <Ionicons
                    name={getCardIcon(method.brand)}
                    size={20}
                    color={COLORS.textSecondary}
                  />
                  <View style={styles.rowContent}>
                    <Text style={styles.rowLabel}>
                      {method.brand?.toUpperCase()} •••• {method.last4}
                    </Text>
                    <Text style={styles.rowValue}>
                      Expires {method.expMonth}/{method.expYear}
                    </Text>
                  </View>
                </View>
              </React.Fragment>
            ))
          )}

          {user?.monthly_limit && (
            <>
              <View style={styles.divider} />
              <View style={styles.row}>
                <Ionicons name="shield-outline" size={20} color={COLORS.textSecondary} />
                <View style={styles.rowContent}>
                  <Text style={styles.rowLabel}>Monthly Limit</Text>
                  <Text style={styles.rowValue}>${user.monthly_limit.toFixed(2)}</Text>
                </View>
              </View>
            </>
          )}
        </View>
      </View>

      {/* Notifications Section */}
      <View style={styles.section}>
        <Text style={styles.sectionTitle}>Notifications</Text>
        <View style={styles.card}>
          <View style={styles.row}>
            <Ionicons name="notifications-outline" size={20} color={COLORS.textSecondary} />
            <View style={styles.rowContent}>
              <Text style={styles.rowLabel}>Push Notifications</Text>
              <Text style={styles.rowDescription}>
                Get reminders before your alarm
              </Text>
            </View>
            <Switch
              value={notificationsEnabled}
              onValueChange={setNotificationsEnabled}
              trackColor={{ false: COLORS.border, true: COLORS.primary }}
              thumbColor={COLORS.text}
            />
          </View>
        </View>
      </View>

      {/* Support Section */}
      <View style={styles.section}>
        <Text style={styles.sectionTitle}>Support</Text>
        <View style={styles.card}>
          <TouchableOpacity style={styles.row}>
            <Ionicons name="help-circle-outline" size={20} color={COLORS.textSecondary} />
            <View style={styles.rowContent}>
              <Text style={styles.rowLabel}>Help & FAQ</Text>
            </View>
            <Ionicons name="chevron-forward" size={20} color={COLORS.textSecondary} />
          </TouchableOpacity>
          <View style={styles.divider} />
          <TouchableOpacity style={styles.row}>
            <Ionicons name="document-text-outline" size={20} color={COLORS.textSecondary} />
            <View style={styles.rowContent}>
              <Text style={styles.rowLabel}>Terms of Service</Text>
            </View>
            <Ionicons name="chevron-forward" size={20} color={COLORS.textSecondary} />
          </TouchableOpacity>
          <View style={styles.divider} />
          <TouchableOpacity style={styles.row}>
            <Ionicons name="lock-closed-outline" size={20} color={COLORS.textSecondary} />
            <View style={styles.rowContent}>
              <Text style={styles.rowLabel}>Privacy Policy</Text>
            </View>
            <Ionicons name="chevron-forward" size={20} color={COLORS.textSecondary} />
          </TouchableOpacity>
        </View>
      </View>

      {/* Actions Section */}
      <View style={styles.section}>
        <TouchableOpacity style={styles.logoutButton} onPress={handleLogout}>
          <Ionicons name="log-out-outline" size={20} color={COLORS.error} />
          <Text style={styles.logoutText}>Log Out</Text>
        </TouchableOpacity>

        <TouchableOpacity style={styles.deleteButton} onPress={handleDeleteAccount}>
          <Text style={styles.deleteText}>Delete Account</Text>
        </TouchableOpacity>
      </View>

      <Text style={styles.version}>Wake Up Stakes v1.0.0</Text>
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
    paddingBottom: 48,
  },
  section: {
    marginBottom: 24,
  },
  sectionTitle: {
    fontSize: 14,
    fontWeight: '600',
    color: COLORS.textSecondary,
    marginBottom: 8,
    marginLeft: 4,
    textTransform: 'uppercase',
  },
  card: {
    backgroundColor: COLORS.card,
    borderRadius: 12,
    overflow: 'hidden',
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    padding: 16,
    gap: 12,
  },
  rowContent: {
    flex: 1,
  },
  rowLabel: {
    fontSize: 16,
    color: COLORS.text,
    marginBottom: 2,
  },
  rowValue: {
    fontSize: 14,
    color: COLORS.textSecondary,
  },
  rowDescription: {
    fontSize: 13,
    color: COLORS.textSecondary,
  },
  divider: {
    height: 1,
    backgroundColor: COLORS.border,
    marginLeft: 48,
  },
  logoutButton: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
    backgroundColor: COLORS.card,
    padding: 16,
    borderRadius: 12,
    marginBottom: 12,
  },
  logoutText: {
    fontSize: 16,
    fontWeight: '500',
    color: COLORS.error,
  },
  deleteButton: {
    alignItems: 'center',
    padding: 16,
  },
  deleteText: {
    fontSize: 14,
    color: COLORS.textSecondary,
  },
  version: {
    textAlign: 'center',
    fontSize: 13,
    color: COLORS.textSecondary,
    marginTop: 8,
  },
});
