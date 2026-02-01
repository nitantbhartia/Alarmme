import * as Notifications from 'expo-notifications';
import * as Device from 'expo-device';
import { Platform } from 'react-native';
import { Alarm } from '../types';

Notifications.setNotificationHandler({
  handleNotification: async () => ({
    shouldShowAlert: true,
    shouldPlaySound: true,
    shouldSetBadge: false,
  }),
});

export async function registerForPushNotifications(): Promise<string | null> {
  let token: string | null = null;

  if (Platform.OS === 'android') {
    await Notifications.setNotificationChannelAsync('alarm', {
      name: 'Alarm',
      importance: Notifications.AndroidImportance.MAX,
      vibrationPattern: [0, 250, 250, 250],
      sound: 'alarm.wav',
    });
  }

  if (Device.isDevice) {
    const { status: existingStatus } = await Notifications.getPermissionsAsync();
    let finalStatus = existingStatus;

    if (existingStatus !== 'granted') {
      const { status } = await Notifications.requestPermissionsAsync();
      finalStatus = status;
    }

    if (finalStatus !== 'granted') {
      console.log('Failed to get push token for push notification!');
      return null;
    }

    token = (await Notifications.getExpoPushTokenAsync()).data;
  } else {
    console.log('Must use physical device for Push Notifications');
  }

  return token;
}

export async function scheduleAlarmNotification(alarm: Alarm): Promise<string> {
  const [hours, minutes] = alarm.alarm_time.split(':').map(Number);

  const trigger: Notifications.NotificationTriggerInput = {
    hour: hours,
    minute: minutes,
    repeats: true,
  };

  const notificationId = await Notifications.scheduleNotificationAsync({
    content: {
      title: 'Wake Up! ⏰',
      body: `Time to wake up! Snooze costs $${alarm.penalty_amount.toFixed(2)}`,
      sound: 'alarm.wav',
      data: { alarmId: alarm.id },
      priority: Notifications.AndroidNotificationPriority.MAX,
    },
    trigger,
  });

  return notificationId;
}

export async function scheduleReminderNotification(
  alarm: Alarm,
  minutesBefore: number = 2
): Promise<string> {
  const [hours, minutes] = alarm.alarm_time.split(':').map(Number);

  let reminderHours = hours;
  let reminderMinutes = minutes - minutesBefore;

  if (reminderMinutes < 0) {
    reminderMinutes += 60;
    reminderHours -= 1;
    if (reminderHours < 0) {
      reminderHours = 23;
    }
  }

  const trigger: Notifications.NotificationTriggerInput = {
    hour: reminderHours,
    minute: reminderMinutes,
    repeats: true,
  };

  const notificationId = await Notifications.scheduleNotificationAsync({
    content: {
      title: 'Alarm in 2 minutes',
      body: `Your alarm is about to go off. Get ready!`,
      sound: true,
      data: { alarmId: alarm.id, type: 'reminder' },
    },
    trigger,
  });

  return notificationId;
}

export async function cancelAlarmNotification(notificationId: string): Promise<void> {
  await Notifications.cancelScheduledNotificationAsync(notificationId);
}

export async function cancelAllNotifications(): Promise<void> {
  await Notifications.cancelAllScheduledNotificationsAsync();
}

export async function getAllScheduledNotifications() {
  return Notifications.getAllScheduledNotificationsAsync();
}

export function addNotificationReceivedListener(
  callback: (notification: Notifications.Notification) => void
) {
  return Notifications.addNotificationReceivedListener(callback);
}

export function addNotificationResponseReceivedListener(
  callback: (response: Notifications.NotificationResponse) => void
) {
  return Notifications.addNotificationResponseReceivedListener(callback);
}
