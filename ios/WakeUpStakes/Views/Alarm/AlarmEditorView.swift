import SwiftUI

struct AlarmEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var alarmManager: AlarmManager

    let alarm: Alarm?

    @State private var selectedTime: Date
    @State private var selectedDays: [Weekday]
    @State private var stakeAmount: Decimal
    @State private var escalationEnabled: Bool
    @State private var isSaving = false

    init(alarm: Alarm?) {
        self.alarm = alarm

        if let alarm = alarm {
            _selectedTime = State(initialValue: alarm.time)
            _selectedDays = State(initialValue: alarm.days)
            _stakeAmount = State(initialValue: alarm.stakeAmount)
            _escalationEnabled = State(initialValue: alarm.escalationEnabled)
        } else {
            // Default values for new alarm
            let defaultTime = Calendar.current.date(bySettingHour: 6, minute: 30, second: 0, of: Date())!
            _selectedTime = State(initialValue: defaultTime)
            _selectedDays = State(initialValue: Weekday.weekdays)
            _stakeAmount = State(initialValue: Decimal(UserDefaults.standard.double(forKey: "defaultStakeAmount")) )
            _escalationEnabled = State(initialValue: false)

            if _stakeAmount.wrappedValue == 0 {
                _stakeAmount = State(initialValue: 5)
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    // Time Picker
                    TimePickerSection(selectedTime: $selectedTime)

                    // Days Selection
                    DaysSection(selectedDays: $selectedDays)

                    // Stake Amount
                    StakeSection(amount: $stakeAmount)

                    // Escalation Toggle
                    EscalationSection(enabled: $escalationEnabled)

                    // Delete Button (for existing alarms)
                    if alarm != nil {
                        Button(role: .destructive) {
                            deleteAlarm()
                        } label: {
                            Text("Delete Alarm")
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                        .padding(.top, 16)
                    }
                }
                .padding(24)
            }
            .background(Color.background)
            .navigationTitle(alarm == nil ? "New Alarm" : "Edit Alarm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveAlarm()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(.accent)
                    .disabled(isSaving || selectedDays.isEmpty)
                }
            }
        }
    }

    private func saveAlarm() {
        isSaving = true

        Task {
            do {
                if var existingAlarm = alarm {
                    existingAlarm.time = selectedTime
                    existingAlarm.days = selectedDays
                    existingAlarm.stakeAmount = stakeAmount
                    existingAlarm.escalationEnabled = escalationEnabled
                    try await alarmManager.updateAlarm(existingAlarm)
                } else {
                    try await alarmManager.createAlarm(
                        time: selectedTime,
                        days: selectedDays,
                        stakeAmount: stakeAmount
                    )
                }
                dismiss()
            } catch {
                // Handle error
                isSaving = false
            }
        }
    }

    private func deleteAlarm() {
        guard let alarmId = alarm?.id else { return }

        Task {
            try? await alarmManager.deleteAlarm(id: alarmId)
            dismiss()
        }
    }
}

// MARK: - Time Picker Section
struct TimePickerSection: View {
    @Binding var selectedTime: Date

    var body: some View {
        VStack(spacing: 12) {
            Text("WAKE UP TIME")
                .font(.caption)
                .foregroundColor(.textMuted)
                .tracking(1.2)

            DatePicker(
                "",
                selection: $selectedTime,
                displayedComponents: .hourAndMinute
            )
            .datePickerStyle(.wheel)
            .labelsHidden()
            .frame(height: 150)
            .colorScheme(.dark)
        }
        .padding(20)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

// MARK: - Days Section
struct DaysSection: View {
    @Binding var selectedDays: [Weekday]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("REPEAT")
                .font(.caption)
                .foregroundColor(.textMuted)
                .tracking(1.2)

            // Quick Presets
            HStack(spacing: 8) {
                PresetButton(
                    title: "Weekdays",
                    isSelected: selectedDays == Weekday.weekdays
                ) {
                    selectedDays = Weekday.weekdays
                }

                PresetButton(
                    title: "Every day",
                    isSelected: selectedDays.count == 7
                ) {
                    selectedDays = Weekday.allCases
                }

                PresetButton(
                    title: "Weekends",
                    isSelected: selectedDays == Weekday.weekends
                ) {
                    selectedDays = Weekday.weekends
                }
            }

            // Individual Days
            HStack(spacing: 8) {
                ForEach(Weekday.allCases) { day in
                    DayButton(
                        day: day,
                        isSelected: selectedDays.contains(day)
                    ) {
                        if selectedDays.contains(day) {
                            selectedDays.removeAll { $0 == day }
                        } else {
                            selectedDays.append(day)
                            selectedDays.sort { $0.rawValue < $1.rawValue }
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct PresetButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .background : .textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? Color.accent : Color.background)
                .clipShape(Capsule())
        }
    }
}

struct DayButton: View {
    let day: Weekday
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(day.initial)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(isSelected ? .background : .textSecondary)
                .frame(width: 36, height: 36)
                .background(isSelected ? Color.accent : Color.background)
                .clipShape(Circle())
        }
    }
}

// MARK: - Stake Section
struct StakeSection: View {
    @Binding var amount: Decimal

    let presets: [Decimal] = [1, 2, 5, 10]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("SNOOZE STAKE")
                .font(.caption)
                .foregroundColor(.textMuted)
                .tracking(1.2)

            HStack(spacing: 12) {
                ForEach(presets, id: \.self) { preset in
                    Button {
                        amount = preset
                        HapticManager.shared.impact(.light)
                    } label: {
                        Text("$\(NSDecimalNumber(decimal: preset).intValue)")
                            .font(.headline)
                            .foregroundColor(amount == preset ? .background : .textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(amount == preset ? Color.accent : Color.background)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }

            Text("You'll pay this amount to your partner each time you snooze")
                .font(.caption)
                .foregroundColor(.textMuted)
        }
        .padding(20)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

// MARK: - Escalation Section
struct EscalationSection: View {
    @Binding var enabled: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: $enabled) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Escalating Stakes")
                        .font(.body)
                        .foregroundColor(.textPrimary)

                    Text("Each snooze costs more than the last")
                        .font(.caption)
                        .foregroundColor(.textMuted)
                }
            }
            .tint(.accent)

            if enabled {
                HStack {
                    Text("1st: $5")
                    Image(systemName: "arrow.right")
                        .font(.caption)
                    Text("2nd: $7.50")
                    Image(systemName: "arrow.right")
                        .font(.caption)
                    Text("3rd: $11.25")
                }
                .font(.caption)
                .foregroundColor(.ember)
            }
        }
        .padding(20)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

#Preview {
    AlarmEditorView(alarm: .preview)
        .environmentObject(AlarmManager())
}
