import SwiftUI

struct AlarmFiringView: View {
    @EnvironmentObject var alarmManager: AlarmManager
    @State private var currentTime = Date()
    @State private var showSnoozeOptions = false
    @State private var selectedSnoozeDuration = 5
    @State private var pulseAnimation = false
    @State private var moneyFlyingAnimation = false

    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var alarm: Alarm? {
        guard let id = alarmManager.firingAlarmId else { return nil }
        return alarmManager.alarms.first { $0.id == id }
    }

    var body: some View {
        ZStack {
            // Background with subtle pulse
            Color.background
                .overlay(
                    RadialGradient(
                        colors: [Color.ember.opacity(pulseAnimation ? 0.15 : 0.05), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 400
                    )
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: pulseAnimation)

            VStack(spacing: 0) {
                Spacer()

                // Current Time
                VStack(spacing: 4) {
                    Text(timeString)
                        .font(.system(size: 80, weight: .ultraLight, design: .serif))
                        .foregroundColor(.textPrimary)
                        .monospacedDigit()

                    Text(dateString)
                        .font(.subheadline)
                        .foregroundColor(.textMuted)
                }

                Spacer()

                // Streak Warning
                if alarmManager.streak.currentStreak > 0 {
                    StreakWarningView(streak: alarmManager.streak)
                        .padding(.bottom, 32)
                }

                // Action Buttons
                VStack(spacing: 16) {
                    // I'm Up Button - Large, inviting
                    Button {
                        Task {
                            await alarmManager.dismissAlarm(wokeUp: true)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "sun.max.fill")
                                .font(.title2)

                            Text("I'm Up")
                                .font(.title2)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 72)
                        .background(Color.success)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }

                    // Snooze Button - Smaller, with cost
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            showSnoozeOptions.toggle()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "moon.zzz.fill")
                                .font(.body)

                            if let alarm = alarm, let partner = alarmManager.partner {
                                Text("Snooze ($\(NSDecimalNumber(decimal: alarmManager.currentSnoozeCost).stringValue) to \(partner.displayName))")
                                    .font(.body)
                            } else {
                                Text("Snooze")
                                    .font(.body)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.danger.opacity(0.15))
                        .foregroundColor(.danger)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.danger.opacity(0.3), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    // Snooze Duration Options
                    if showSnoozeOptions {
                        VStack(spacing: 12) {
                            Text("Snooze for...")
                                .font(.footnote)
                                .foregroundColor(.textMuted)

                            HStack(spacing: 12) {
                                ForEach([5, 10, 15], id: \.self) { minutes in
                                    SnoozeOptionButton(
                                        minutes: minutes,
                                        isSelected: selectedSnoozeDuration == minutes,
                                        action: {
                                            selectedSnoozeDuration = minutes
                                        }
                                    )
                                }
                            }

                            Button {
                                Task {
                                    await alarmManager.snoozeAlarm(duration: selectedSnoozeDuration)
                                }
                                withAnimation {
                                    moneyFlyingAnimation = true
                                }
                            } label: {
                                Text("Confirm Snooze")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 44)
                                    .background(Color.danger)
                                    .foregroundColor(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .padding(.top, 8)
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .opacity
                        ))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
            }

            // Money Flying Animation
            if moneyFlyingAnimation, let partner = alarmManager.partner {
                MoneyFlyingView(
                    amount: alarmManager.currentSnoozeCost,
                    partnerName: partner.displayName
                )
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        moneyFlyingAnimation = false
                    }
                }
            }
        }
        .onReceive(timer) { time in
            currentTime = time
        }
        .onAppear {
            pulseAnimation = true
            HapticManager.shared.continuous()
        }
        .onDisappear {
            HapticManager.shared.stop()
        }
    }

    private var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm"
        return formatter.string(from: currentTime)
    }

    private var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: currentTime)
    }
}

// MARK: - Streak Warning
struct StreakWarningView: View {
    let streak: Streak
    @State private var isShaking = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "flame.fill")
                .font(.title2)
                .foregroundColor(.ember)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(streak.currentStreak) day streak")
                    .font(.headline)
                    .foregroundColor(.textPrimary)

                Text("Don't break it!")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .modifier(ShakeEffect(shakes: isShaking ? 2 : 0))
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                isShaking = true
            }
        }
    }
}

// MARK: - Snooze Option Button
struct SnoozeOptionButton: View {
    let minutes: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("\(minutes) min")
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .background : .textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(isSelected ? Color.accent : Color.surface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

// MARK: - Money Flying Animation
struct MoneyFlyingView: View {
    let amount: Decimal
    let partnerName: String

    @State private var offset: CGFloat = 0
    @State private var opacity: Double = 1

    var body: some View {
        VStack(spacing: 8) {
            Text("-$\(NSDecimalNumber(decimal: amount).stringValue)")
                .font(.system(size: 48, weight: .bold, design: .serif))
                .foregroundColor(.danger)

            Text("to \(partnerName)")
                .font(.body)
                .foregroundColor(.textSecondary)
        }
        .offset(y: offset)
        .opacity(opacity)
        .onAppear {
            withAnimation(.easeOut(duration: 1.5)) {
                offset = -200
                opacity = 0
            }
        }
    }
}

// MARK: - Shake Effect
struct ShakeEffect: GeometryEffect {
    var shakes: CGFloat

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let translation = sin(shakes * .pi * 2) * 3
        return ProjectionTransform(CGAffineTransform(translationX: translation, y: 0))
    }
}

#Preview {
    AlarmFiringView()
        .environmentObject({
            let manager = AlarmManager()
            manager.isAlarmFiring = true
            manager.firingAlarmId = "preview"
            manager.currentSnoozeCost = 5
            return manager
        }())
}
