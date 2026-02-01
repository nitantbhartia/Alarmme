import React from 'react';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import { AuthStackParamList } from './types';
import { WelcomeScreen } from '../screens/WelcomeScreen';
import { LoginScreen } from '../screens/LoginScreen';
import { SignupScreen } from '../screens/SignupScreen';
import { PaymentSetupScreen } from '../screens/PaymentSetupScreen';
import { AlarmSetupScreen } from '../screens/AlarmSetupScreen';
import { COLORS } from '../utils/constants';

const Stack = createNativeStackNavigator<AuthStackParamList>();

export function AuthNavigator() {
  return (
    <Stack.Navigator
      screenOptions={{
        headerStyle: {
          backgroundColor: COLORS.background,
        },
        headerTintColor: COLORS.text,
        headerShadowVisible: false,
        contentStyle: {
          backgroundColor: COLORS.background,
        },
      }}
    >
      <Stack.Screen
        name="Welcome"
        component={WelcomeScreen}
        options={{ headerShown: false }}
      />
      <Stack.Screen
        name="Login"
        component={LoginScreen}
        options={{ title: 'Log In' }}
      />
      <Stack.Screen
        name="Signup"
        component={SignupScreen}
        options={{ title: 'Create Account' }}
      />
      <Stack.Screen
        name="PaymentSetup"
        component={PaymentSetupScreen}
        options={{ title: 'Add Payment Method', headerBackVisible: false }}
      />
      <Stack.Screen
        name="AlarmSetup"
        component={AlarmSetupScreen}
        options={{ title: 'Create Your First Alarm', headerBackVisible: false }}
      />
    </Stack.Navigator>
  );
}
