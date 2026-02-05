import SwiftUI
import Combine
import UserNotifications

@MainActor
class AlarmManager: ObservableObject {
    @Published var alarms: [Alarm] = []
    @Published var streak: Streak = .empty
    @Published var partner: Partner?
    @Published var partnership: Partnership?
    @Published var recentEvents: [AlarmEvent] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Active alarm state
    @Published var isAlarmFiring = false
    @Published var firingAlarmId: String?
    @Published var currentSnoozeCount = 0
    @Published var currentSnoozeCost: Decimal = 0

    private let supabase = SupabaseService.shared
    private var cancellables = Set<AnyCancellable>()

    var primaryAlarm: Alarm? {
        alarms.first { $0.isActive }
    }

    init() {
        setupNotificationObservers()
    }

    // MARK: - Data Loading

    func loadData() async {
        guard supabase.isAuthenticated else { return }

        isLoading = true

        do {
            async let alarmsTask = supabase.fetchAlarms()
            async let streakTask = supabase.fetchStreak()
            async let partnershipTask = supabase.fetchPartnership()
            async let eventsTask = supabase.fetchAlarmEvents(forDays: 30)

            let (alarms, streak, partnershipResult, events) = try await (
                alarmsTask,
                streakTask,
                partnershipTask,
                eventsTask
            )

            self.alarms = alarms
            self.streak = streak
            self.recentEvents = events

            if let (partnership, partner) = partnershipResult {
                self.partnership = partnership
                self.partner = partner
            }

            // Schedule notifications for active alarms
            await scheduleAlarmNotifications()

        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Alarm Management

    func createAlarm(time: Date, days: [Weekday], stakeAmount: Decimal) async throws {
        guard let userId = supabase.currentUser?.id else {
            throw SupabaseError.unauthorized
        }

        let alarm = Alarm(
            id: UUID().uuidString,
            userId: userId,
            time: time,
            days: days,
            isActive: true,
            stakeAmount: stakeAmount,
            escalationEnabled: false,
            escalationMultiplier: 1.5,
            dailyCap: nil,
            createdAt: Date(),
            updatedAt: Date()
        )

        let savedAlarm = try await supabase.createAlarm(alarm)
        alarms.append(savedAlarm)

        await scheduleAlarmNotifications()
    }

    func updateAlarm(_ alarm: Alarm) async throws {
        let updatedAlarm = try await supabase.updateAlarm(alarm)

        if let index = alarms.firstIndex(where: { $0.id == alarm.id }) {
            alarms[index] = updatedAlarm
        }

        await scheduleAlarmNotifications()
    }

    func deleteAlarm(id: String) async throws {
        try await supabase.deleteAlarm(id: id)
        alarms.removeAll { $0.id == id }

        await scheduleAlarmNotifications()
    }

    func toggleAlarm(_ alarm: Alarm) async throws {
        var updated = alarm
        updated.isActive.toggle()
        try await updateAlarm(updated)
    }

    // MARK: - Alarm Firing Logic

    func triggerAlarm(alarmId: String) {
        guard let alarm = alarms.first(where: { $0.id == alarmId }) else { return }

        firingAlarmId = alarmId
        currentSnoozeCount = 0
        currentSnoozeCost = alarm.stakeAmount
        isAlarmFiring = true

        HapticManager.shared.notification(.warning)
    }

    func dismissAlarm(wokeUp: Bool) async {
        guard let alarmId = firingAlarmId,
              let alarm = alarms.first(where: { $0.id == alarmId }) else {
            return
        }

        let totalPaid = currentSnoozeCost * Decimal(currentSnoozeCount)

        do {
            // Record the event
            _ = try await supabase.recordAlarmEvent(
                alarmId: alarmId,
                result: wokeUp ? .wokeUp : .dismissed,
                snoozeCount: currentSnoozeCount,
                totalPaid: totalPaid,
                partnerId: partner?.id
            )

            // Update streak
            if wokeUp {
                streak = try await supabase.updateStreak(wokeUp: true)
                HapticManager.shared.notification(.success)
            } else if currentSnoozeCount > 0 {
                streak = try await supabase.updateStreak(wokeUp: false)
            }

        } catch {
            errorMessage = error.localizedDescription
        }

        resetAlarmState()
    }

    func snoozeAlarm(duration: Int = 5) async {
        guard let alarmId = firingAlarmId,
              let alarm = alarms.first(where: { $0.id == alarmId }) else {
            return
        }

        currentSnoozeCount += 1

        // Calculate cost with escalation
        var cost = alarm.stakeAmount
        if alarm.escalationEnabled {
            for _ in 1..<currentSnoozeCount {
                cost *= Decimal(alarm.escalationMultiplier)
            }
        }

        // Apply daily cap if set
        if let cap = alarm.dailyCap {
            let totalSoFar = cost * Decimal(currentSnoozeCount - 1)
            let remaining = cap - totalSoFar
            cost = min(cost, max(0, remaining))
        }

        currentSnoozeCost = cost

        // Process payment if we have a partner
        if let partnerId = partner?.id, cost > 0 {
            do {
                _ = try await supabase.createTransaction(
                    toUserId: partnerId,
                    amount: cost,
                    alarmEventId: nil
                )

                // Update streak (snoozed = streak broken)
                streak = try await supabase.updateStreak(wokeUp: false)

            } catch {
                errorMessage = "Payment failed: \(error.localizedDescription)"
            }
        }

        HapticManager.shared.notification(.error)

        // Schedule snooze notification
        await scheduleSnoozeNotification(alarmId: alarmId, minutes: duration)

        isAlarmFiring = false
    }

    private func resetAlarmState() {
        isAlarmFiring = false
        firingAlarmId = nil
        currentSnoozeCount = 0
        currentSnoozeCost = 0
    }

    // MARK: - Notifications

    private func setupNotificationObservers() {
        NotificationCenter.default.publisher(for: .alarmTriggered)
            .compactMap { $0.userInfo?["alarmId"] as? String }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] alarmId in
                self?.triggerAlarm(alarmId: alarmId)
            }
            .store(in: &cancellables)
    }

    func scheduleAlarmNotifications() async {
        let notificationService = NotificationService.shared
        await notificationService.cancelAllAlarmNotifications()

        for alarm in alarms where alarm.isActive {
            await notificationService.scheduleAlarm(alarm)
        }
    }

    private func scheduleSnoozeNotification(alarmId: String, minutes: Int) async {
        await NotificationService.shared.scheduleSnooze(
            alarmId: alarmId,
            minutes: minutes
        )
    }

    // MARK: - Statistics

    func calculateStats() -> AlarmStats {
        let calendar = Calendar.current
        let thirtyDaysAgo = calendar.date(byAdding: .day, value: -30, to: Date())!

        let recentEvents = recentEvents.filter { $0.date >= thirtyDaysAgo }

        let wokeUpCount = recentEvents.filter { $0.result == .wokeUp }.count
        let snoozedCount = recentEvents.filter { $0.result == .snoozed }.count
        let totalEvents = wokeUpCount + snoozedCount

        let totalPaid = recentEvents.reduce(Decimal(0)) { $0 + $1.totalPaid }
        let totalSnoozes = recentEvents.reduce(0) { $0 + $1.snoozeCount }

        // Money saved = (days woke up on time) × (stake amount)
        let avgStake = primaryAlarm?.stakeAmount ?? 5
        let moneySaved = Decimal(wokeUpCount) * avgStake

        return AlarmStats(
            totalWakeUps: wokeUpCount,
            totalSnoozes: totalSnoozes,
            totalPaid: totalPaid,
            moneySaved: moneySaved,
            successRate: totalEvents > 0 ? Double(wokeUpCount) / Double(totalEvents) : 0
        )
    }
}

// MARK: - Stats Model
struct AlarmStats {
    let totalWakeUps: Int
    let totalSnoozes: Int
    let totalPaid: Decimal
    let moneySaved: Decimal
    let successRate: Double

    var successPercentage: Int {
        Int(successRate * 100)
    }
}

// MARK: - Notification Extension
extension Notification.Name {
    static let alarmTriggered = Notification.Name("alarmTriggered")
}
