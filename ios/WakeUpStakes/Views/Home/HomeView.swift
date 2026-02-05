import SwiftUI

struct HomeView: View {
    @EnvironmentObject var alarmManager: AlarmManager
    @State private var currentTime = Date()
    @State private var showAlarmEditor = false
    @State private var showStreakHistory = false
    @State private var showSettings = false

    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.background.ignoresSafeArea()

            GeometryReader { geometry in
                VStack(spacing: 0) {
                    // Top Section - Asymmetric layout
                    HStack {
                        Spacer()

                        // Settings button tucked in corner
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                                .font(.system(size: 20))
                                .foregroundColor(.textMuted)
                        }
                        .padding(.trailing, 24)
                        .padding(.top, 16)
                    }

                    Spacer()

                    // Analog Clock - Main focus
                    AnalogClockView(time: currentTime)
                        .frame(width: min(geometry.size.width - 80, 280))
                        .padding(.bottom, 32)

                    // Tomorrow's Alarm
                    if let alarm = alarmManager.primaryAlarm {
                        VStack(spacing: 8) {
                            Text("Tomorrow")
                                .font(.footnote)
                                .foregroundColor(.textMuted)
                                .textCase(.uppercase)
                                .tracking(1.2)

                            Button {
                                showAlarmEditor = true
                            } label: {
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text(alarm.timeString)
                                        .font(.clockTime)
                                        .foregroundColor(.textPrimary)

                                    Text(alarm.periodString)
                                        .font(.title2)
                                        .foregroundColor(.textSecondary)
                                }
                            }

                            // Stake amount - small, subtle
                            Text("$\(NSDecimalNumber(decimal: alarm.stakeAmount).stringValue) stake")
                                .font(.caption)
                                .foregroundColor(.ember)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Color.ember.opacity(0.15))
                                .clipShape(Capsule())
                        }
                    } else {
                        // No alarm set
                        Button {
                            showAlarmEditor = true
                        } label: {
                            VStack(spacing: 12) {
                                Image(systemName: "plus.circle")
                                    .font(.system(size: 40))
                                    .foregroundColor(.accent)

                                Text("Set your wake-up time")
                                    .font(.body)
                                    .foregroundColor(.textSecondary)
                            }
                        }
                    }

                    Spacer()

                    // Bottom Section
                    HStack(alignment: .bottom) {
                        // Streak - tucked in corner like bedside clock
                        Button {
                            showStreakHistory = true
                        } label: {
                            StreakBadge(streak: alarmManager.streak)
                        }

                        Spacer()

                        // Partner avatar
                        if let partner = alarmManager.partner {
                            PartnerAvatarView(partner: partner)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 32)
                }
            }
        }
        .onReceive(timer) { time in
            currentTime = time
        }
        .sheet(isPresented: $showAlarmEditor) {
            AlarmEditorView(alarm: alarmManager.primaryAlarm)
        }
        .sheet(isPresented: $showStreakHistory) {
            StreakHistoryView()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .task {
            await alarmManager.loadData()
        }
    }
}

// MARK: - Analog Clock
struct AnalogClockView: View {
    let time: Date

    private var hourAngle: Double {
        let hour = Double(Calendar.current.component(.hour, from: time) % 12)
        let minute = Double(Calendar.current.component(.minute, from: time))
        return (hour + minute / 60) * 30 - 90
    }

    private var minuteAngle: Double {
        let minute = Double(Calendar.current.component(.minute, from: time))
        let second = Double(Calendar.current.component(.second, from: time))
        return (minute + second / 60) * 6 - 90
    }

    private var secondAngle: Double {
        let second = Double(Calendar.current.component(.second, from: time))
        return second * 6 - 90
    }

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = size / 2

            ZStack {
                // Clock face
                Circle()
                    .fill(Color.surface)
                    .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)

                // Hour markers
                ForEach(0..<12, id: \.self) { hour in
                    ClockMarker(hour: hour, radius: radius)
                }

                // Hour hand
                ClockHand(
                    angle: hourAngle,
                    length: radius * 0.5,
                    width: 4,
                    color: .textPrimary
                )

                // Minute hand
                ClockHand(
                    angle: minuteAngle,
                    length: radius * 0.7,
                    width: 3,
                    color: .textPrimary
                )

                // Second hand
                ClockHand(
                    angle: secondAngle,
                    length: radius * 0.75,
                    width: 1.5,
                    color: .accent
                )

                // Center dot
                Circle()
                    .fill(Color.accent)
                    .frame(width: 10, height: 10)
            }
            .frame(width: size, height: size)
            .position(center)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct ClockMarker: View {
    let hour: Int
    let radius: CGFloat

    var body: some View {
        let angle = Double(hour) * 30 - 90
        let isMainHour = hour % 3 == 0
        let length: CGFloat = isMainHour ? 16 : 8
        let width: CGFloat = isMainHour ? 3 : 1.5

        Rectangle()
            .fill(isMainHour ? Color.accent : Color.textMuted)
            .frame(width: width, height: length)
            .offset(y: -radius + length / 2 + 12)
            .rotationEffect(.degrees(angle))
    }
}

struct ClockHand: View {
    let angle: Double
    let length: CGFloat
    let width: CGFloat
    let color: Color

    var body: some View {
        RoundedRectangle(cornerRadius: width / 2)
            .fill(color)
            .frame(width: width, height: length)
            .offset(y: -length / 2)
            .rotationEffect(.degrees(angle))
    }
}

// MARK: - Streak Badge
struct StreakBadge: View {
    let streak: Streak
    @State private var isAnimating = false

    var body: some View {
        HStack(spacing: 6) {
            // Flame icon with flicker animation
            Image(systemName: "flame.fill")
                .font(.system(size: 18))
                .foregroundColor(.ember)
                .scaleEffect(isAnimating ? 1.1 : 1.0)
                .animation(
                    .easeInOut(duration: 0.8)
                    .repeatForever(autoreverses: true),
                    value: isAnimating
                )

            Text("\(streak.currentStreak)")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onAppear {
            if streak.currentStreak > 0 {
                isAnimating = true
            }
        }
    }
}

// MARK: - Partner Avatar
struct PartnerAvatarView: View {
    let partner: Partner

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(Color.surface)
                    .frame(width: 48, height: 48)

                if let url = partner.avatarUrl, let imageUrl = URL(string: url) {
                    AsyncImage(url: imageUrl) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Text(partner.initials)
                            .font(.headline)
                            .foregroundColor(.accent)
                    }
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                } else {
                    Text(partner.initials)
                        .font(.headline)
                        .foregroundColor(.accent)
                }
            }

            Text(partner.displayName)
                .font(.caption)
                .foregroundColor(.textMuted)
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(AlarmManager())
}
