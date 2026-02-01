import { NativeStackScreenProps } from '@react-navigation/native-stack';
import { BottomTabScreenProps } from '@react-navigation/bottom-tabs';
import { CompositeScreenProps } from '@react-navigation/native';

export type RootStackParamList = {
  Auth: undefined;
  Main: undefined;
  AlarmFiring: { alarmId: string };
};

export type AuthStackParamList = {
  Welcome: undefined;
  Login: undefined;
  Signup: undefined;
  PaymentSetup: undefined;
  AlarmSetup: undefined;
};

export type MainTabParamList = {
  Home: undefined;
  Alarms: undefined;
  Transactions: undefined;
  Settings: undefined;
};

export type AlarmStackParamList = {
  AlarmList: undefined;
  AlarmDetail: { alarmId: string };
  CreateAlarm: undefined;
  EditAlarm: { alarmId: string };
};

export type RootStackScreenProps<T extends keyof RootStackParamList> =
  NativeStackScreenProps<RootStackParamList, T>;

export type AuthStackScreenProps<T extends keyof AuthStackParamList> =
  NativeStackScreenProps<AuthStackParamList, T>;

export type MainTabScreenProps<T extends keyof MainTabParamList> =
  CompositeScreenProps<
    BottomTabScreenProps<MainTabParamList, T>,
    NativeStackScreenProps<RootStackParamList>
  >;
