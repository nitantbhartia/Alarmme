import React, { useState, useEffect } from 'react';
import {
  View,
  Text,
  StyleSheet,
  TouchableOpacity,
  Alert,
  ActivityIndicator,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { AuthStackScreenProps } from '../navigation/types';
import { api } from '../services/api';
import { COLORS } from '../utils/constants';

type Props = AuthStackScreenProps<'PaymentSetup'>;

export function PaymentSetupScreen({ navigation }: Props) {
  const [isLoading, setIsLoading] = useState(false);
  const [clientSecret, setClientSecret] = useState<string | null>(null);

  useEffect(() => {
    fetchSetupIntent();
  }, []);

  const fetchSetupIntent = async () => {
    try {
      const { clientSecret } = await api.getPaymentSetupIntent();
      setClientSecret(clientSecret);
    } catch (error) {
      console.error('Failed to get setup intent:', error);
    }
  };

  const handleAddCard = async () => {
    setIsLoading(true);
    try {
      // In a real app, this would open the Stripe payment sheet
      // For now, we'll simulate a successful payment method addition
      Alert.alert(
        'Payment Setup',
        'In the full app, this would open Stripe to add your card. For now, proceeding to alarm setup.',
        [
          {
            text: 'Continue',
            onPress: () => navigation.navigate('AlarmSetup'),
          },
        ]
      );
    } catch (error: any) {
      Alert.alert('Error', error.message);
    } finally {
      setIsLoading(false);
    }
  };

  const handleSkip = () => {
    Alert.alert(
      'Skip Payment?',
      'You can add a payment method later, but you won\'t be able to set up snooze penalties until you do.',
      [
        { text: 'Cancel', style: 'cancel' },
        { text: 'Skip', onPress: () => navigation.navigate('AlarmSetup') },
      ]
    );
  };

  return (
    <View style={styles.container}>
      <View style={styles.content}>
        <View style={styles.iconContainer}>
          <Ionicons name="card" size={64} color={COLORS.primary} />
        </View>

        <Text style={styles.title}>Add Payment Method</Text>
        <Text style={styles.subtitle}>
          Add a card to enable snooze penalties.{'\n'}
          You'll only be charged when you hit snooze.
        </Text>

        <View style={styles.infoBox}>
          <Ionicons name="shield-checkmark" size={24} color={COLORS.success} />
          <Text style={styles.infoText}>
            Your payment info is securely stored by Stripe. We never see or store your
            card details.
          </Text>
        </View>

        <View style={styles.benefits}>
          <BenefitItem text="Set custom penalty amounts ($1-$10+)" />
          <BenefitItem text="Choose where your money goes" />
          <BenefitItem text="Cancel or pause anytime" />
        </View>
      </View>

      <View style={styles.buttons}>
        <TouchableOpacity
          style={[styles.button, isLoading && styles.buttonDisabled]}
          onPress={handleAddCard}
          disabled={isLoading}
        >
          {isLoading ? (
            <ActivityIndicator color={COLORS.text} />
          ) : (
            <>
              <Ionicons name="card-outline" size={20} color={COLORS.text} />
              <Text style={styles.buttonText}>Add Debit or Credit Card</Text>
            </>
          )}
        </TouchableOpacity>

        <TouchableOpacity style={styles.skipButton} onPress={handleSkip}>
          <Text style={styles.skipButtonText}>Skip for now</Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

function BenefitItem({ text }: { text: string }) {
  return (
    <View style={styles.benefitItem}>
      <Ionicons name="checkmark-circle" size={20} color={COLORS.success} />
      <Text style={styles.benefitText}>{text}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  content: {
    flex: 1,
    paddingHorizontal: 24,
    paddingTop: 32,
  },
  iconContainer: {
    alignItems: 'center',
    marginBottom: 24,
  },
  title: {
    fontSize: 24,
    fontWeight: 'bold',
    color: COLORS.text,
    textAlign: 'center',
    marginBottom: 12,
  },
  subtitle: {
    fontSize: 16,
    color: COLORS.textSecondary,
    textAlign: 'center',
    lineHeight: 24,
    marginBottom: 32,
  },
  infoBox: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: COLORS.card,
    borderRadius: 12,
    padding: 16,
    gap: 12,
    marginBottom: 32,
  },
  infoText: {
    flex: 1,
    fontSize: 14,
    color: COLORS.textSecondary,
    lineHeight: 20,
  },
  benefits: {
    gap: 16,
  },
  benefitItem: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  benefitText: {
    fontSize: 15,
    color: COLORS.text,
  },
  buttons: {
    paddingHorizontal: 24,
    paddingBottom: 32,
    gap: 12,
  },
  button: {
    backgroundColor: COLORS.primary,
    flexDirection: 'row',
    paddingVertical: 16,
    borderRadius: 12,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
  },
  buttonDisabled: {
    opacity: 0.6,
  },
  buttonText: {
    color: COLORS.text,
    fontSize: 18,
    fontWeight: '600',
  },
  skipButton: {
    paddingVertical: 16,
    alignItems: 'center',
  },
  skipButtonText: {
    color: COLORS.textSecondary,
    fontSize: 16,
  },
});
