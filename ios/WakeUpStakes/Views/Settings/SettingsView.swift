import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var alarmManager: AlarmManager
    @StateObject private var viewModel = SettingsViewModel()
    @State private var showPartnerSheet = false
    @State private var showPaymentSheet = false
    @State private var showDeleteConfirmation = false

    var body: some View {
        NavigationStack {
            List {
                // Alarm Section
                Section {
                    if let alarm = alarmManager.primaryAlarm {
                        NavigationLink {
                            AlarmEditorView(alarm: alarm)
                        } label: {
                            HStack {
                                Label("Wake-up Time", systemImage: "alarm")
                                Spacer()
                                Text("\(alarm.timeString) \(alarm.periodString)")
                                    .foregroundColor(.textSecondary)
                            }
                        }

                        NavigationLink {
                            DaysSelectionView(selectedDays: Binding(
                                get: { alarm.days },
                                set: { newDays in
                                    var updated = alarm
                                    updated.days = newDays
                                    Task {
                                        try? await alarmManager.updateAlarm(updated)
                                    }
                                }
                            ))
                        } label: {
                            HStack {
                                Label("Repeat", systemImage: "repeat")
                                Spacer()
                                Text(alarm.daysDescription)
                                    .foregroundColor(.textSecondary)
                            }
                        }
                    } else {
                        Button {
                            // Show alarm creation
                        } label: {
                            Label("Set Alarm", systemImage: "plus.circle")
                        }
                    }

                    NavigationLink {
                        SoundSelectionView()
                    } label: {
                        HStack {
                            Label("Alarm Sound", systemImage: "speaker.wave.2")
                            Spacer()
                            Text(viewModel.selectedSound)
                                .foregroundColor(.textSecondary)
                        }
                    }
                } header: {
                    Text("Alarm")
                }
                .listRowBackground(Color.surface)

                // Stakes Section
                Section {
                    NavigationLink {
                        StakeSettingsView()
                    } label: {
                        HStack {
                            Label("Stake Amount", systemImage: "dollarsign.circle")
                            Spacer()
                            if let alarm = alarmManager.primaryAlarm {
                                Text("$\(NSDecimalNumber(decimal: alarm.stakeAmount).stringValue)")
                                    .foregroundColor(.textSecondary)
                            }
                        }
                    }

                    Toggle(isOn: $viewModel.escalationEnabled) {
                        Label("Escalating Stakes", systemImage: "arrow.up.right")
                    }
                    .tint(.accent)

                    if viewModel.escalationEnabled {
                        HStack {
                            Label("Multiplier", systemImage: "multiply")
                            Spacer()
                            Text("\(viewModel.escalationMultiplier, specifier: "%.1f")x")
                                .foregroundColor(.textSecondary)
                        }
                    }

                    HStack {
                        Label("Daily Cap", systemImage: "shield")
                        Spacer()
                        Text(viewModel.dailyCap > 0 ? "$\(viewModel.dailyCap, specifier: "%.0f")" : "None")
                            .foregroundColor(.textSecondary)
                    }
                } header: {
                    Text("Stakes")
                } footer: {
                    Text("Escalating stakes increase the cost with each snooze. The daily cap limits your maximum daily loss.")
                }
                .listRowBackground(Color.surface)

                // Partner Section
                Section {
                    if let partner = alarmManager.partner {
                        HStack {
                            PartnerAvatarView(partner: partner)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(partner.displayName)
                                    .font(.body)
                                    .foregroundColor(.textPrimary)

                                Text("Active partner")
                                    .font(.caption)
                                    .foregroundColor(.success)
                            }

                            Spacer()
                        }
                        .padding(.vertical, 4)

                        Button {
                            showPartnerSheet = true
                        } label: {
                            Label("Change Partner", systemImage: "person.2")
                        }
                    } else {
                        Button {
                            showPartnerSheet = true
                        } label: {
                            Label("Add Accountability Partner", systemImage: "person.badge.plus")
                        }
                    }
                } header: {
                    Text("Accountability Partner")
                } footer: {
                    Text("Your partner receives your snooze payments. They can also track your progress.")
                }
                .listRowBackground(Color.surface)

                // Payment Section
                Section {
                    Button {
                        showPaymentSheet = true
                    } label: {
                        Label("Payment Method", systemImage: "creditcard")
                    }

                    NavigationLink {
                        TransactionHistoryView()
                    } label: {
                        Label("Payment History", systemImage: "list.bullet.rectangle")
                    }

                    if alarmManager.partner != nil {
                        NavigationLink {
                            EarningsView()
                        } label: {
                            Label("Your Earnings", systemImage: "arrow.down.circle")
                        }
                    }
                } header: {
                    Text("Payments")
                }
                .listRowBackground(Color.surface)

                // Account Section
                Section {
                    NavigationLink {
                        NotificationSettingsView()
                    } label: {
                        Label("Notifications", systemImage: "bell")
                    }

                    Button {
                        viewModel.signOut()
                        dismiss()
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .foregroundColor(.danger)
                    }

                    Button {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete Account", systemImage: "trash")
                            .foregroundColor(.danger)
                    }
                } header: {
                    Text("Account")
                }
                .listRowBackground(Color.surface)

                // App Info
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.textSecondary)
                    }
                }
                .listRowBackground(Color.surface)
            }
            .scrollContentBackground(.hidden)
            .background(Color.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.accent)
                }
            }
        }
        .sheet(isPresented: $showPartnerSheet) {
            PartnerInviteView()
        }
        .sheet(isPresented: $showPaymentSheet) {
            PaymentMethodView()
        }
        .alert("Delete Account", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                viewModel.deleteAccount()
            }
        } message: {
            Text("This action cannot be undone. All your data will be permanently deleted.")
        }
    }
}

// MARK: - Settings View Model
class SettingsViewModel: ObservableObject {
    @Published var selectedSound = "Gentle Rise"
    @Published var escalationEnabled = false
    @Published var escalationMultiplier: Double = 1.5
    @Published var dailyCap: Double = 0

    private let supabase = SupabaseService.shared

    func signOut() {
        supabase.signOut()
    }

    func deleteAccount() {
        // Implement account deletion
    }
}

// MARK: - Stake Settings View
struct StakeSettingsView: View {
    @EnvironmentObject var alarmManager: AlarmManager
    @State private var stakeAmount: Double = 5

    let presetAmounts: [Double] = [1, 2, 5, 10, 15, 20]

    var body: some View {
        List {
            Section {
                ForEach(presetAmounts, id: \.self) { amount in
                    Button {
                        stakeAmount = amount
                        updateStake()
                    } label: {
                        HStack {
                            Text("$\(Int(amount))")
                                .foregroundColor(.textPrimary)

                            Spacer()

                            if stakeAmount == amount {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accent)
                            }
                        }
                    }
                }
            } header: {
                Text("Preset Amounts")
            }
            .listRowBackground(Color.surface)

            Section {
                HStack {
                    Text("$")
                        .foregroundColor(.textSecondary)

                    TextField("Custom", value: $stakeAmount, format: .number)
                        .keyboardType(.decimalPad)
                        .foregroundColor(.textPrimary)
                }
            } header: {
                Text("Custom Amount")
            }
            .listRowBackground(Color.surface)

            Section {
                Text("This is how much you'll pay each time you hit snooze.")
                    .font(.footnote)
                    .foregroundColor(.textMuted)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.background)
        .navigationTitle("Stake Amount")
        .onAppear {
            if let alarm = alarmManager.primaryAlarm {
                stakeAmount = NSDecimalNumber(decimal: alarm.stakeAmount).doubleValue
            }
        }
    }

    private func updateStake() {
        guard var alarm = alarmManager.primaryAlarm else { return }
        alarm.stakeAmount = Decimal(stakeAmount)
        Task {
            try? await alarmManager.updateAlarm(alarm)
        }
    }
}

// MARK: - Days Selection View
struct DaysSelectionView: View {
    @Binding var selectedDays: [Weekday]

    var body: some View {
        List {
            Section {
                Button {
                    selectedDays = Weekday.allCases
                } label: {
                    HStack {
                        Text("Every day")
                        Spacer()
                        if selectedDays.count == 7 {
                            Image(systemName: "checkmark")
                                .foregroundColor(.accent)
                        }
                    }
                }

                Button {
                    selectedDays = Weekday.weekdays
                } label: {
                    HStack {
                        Text("Weekdays")
                        Spacer()
                        if selectedDays == Weekday.weekdays {
                            Image(systemName: "checkmark")
                                .foregroundColor(.accent)
                        }
                    }
                }

                Button {
                    selectedDays = Weekday.weekends
                } label: {
                    HStack {
                        Text("Weekends")
                        Spacer()
                        if selectedDays == Weekday.weekends {
                            Image(systemName: "checkmark")
                                .foregroundColor(.accent)
                        }
                    }
                }
            }
            .listRowBackground(Color.surface)

            Section {
                ForEach(Weekday.allCases) { day in
                    Button {
                        if selectedDays.contains(day) {
                            selectedDays.removeAll { $0 == day }
                        } else {
                            selectedDays.append(day)
                            selectedDays.sort { $0.rawValue < $1.rawValue }
                        }
                    } label: {
                        HStack {
                            Text(day.name)
                                .foregroundColor(.textPrimary)

                            Spacer()

                            if selectedDays.contains(day) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accent)
                            }
                        }
                    }
                }
            } header: {
                Text("Custom")
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Color.background)
        .navigationTitle("Repeat")
    }
}

// MARK: - Sound Selection View
struct SoundSelectionView: View {
    @State private var selectedSound = "Gentle Rise"

    let sounds = [
        "Gentle Rise",
        "Morning Light",
        "Soft Chimes",
        "Forest Birds",
        "Classic Alarm"
    ]

    var body: some View {
        List {
            ForEach(sounds, id: \.self) { sound in
                Button {
                    selectedSound = sound
                } label: {
                    HStack {
                        Text(sound)
                            .foregroundColor(.textPrimary)

                        Spacer()

                        if selectedSound == sound {
                            Image(systemName: "checkmark")
                                .foregroundColor(.accent)
                        }
                    }
                }
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Color.background)
        .navigationTitle("Alarm Sound")
    }
}

// MARK: - Placeholder Views
struct NotificationSettingsView: View {
    @State private var preAlarmNotification = true
    @State private var streakMilestones = true

    var body: some View {
        List {
            Toggle("Pre-alarm reminder", isOn: $preAlarmNotification)
            Toggle("Streak milestones", isOn: $streakMilestones)
        }
        .scrollContentBackground(.hidden)
        .background(Color.background)
        .navigationTitle("Notifications")
        .listRowBackground(Color.surface)
    }
}

struct TransactionHistoryView: View {
    var body: some View {
        Text("Transaction History")
            .navigationTitle("History")
    }
}

struct EarningsView: View {
    var body: some View {
        Text("Earnings from your partner's snoozes")
            .navigationTitle("Earnings")
    }
}

struct PartnerInviteView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("Invite a Partner")
                    .font(.title2)

                TextField("Partner's email", text: $email)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)

                Button("Send Invite") {
                    // Send invite
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(.accent)

                Spacer()
            }
            .padding()
            .background(Color.background)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

struct PaymentMethodView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack {
                Text("Payment Method Setup")
                Text("Stripe Connect integration would go here")
            }
            .padding()
            .background(Color.background)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(AlarmManager())
}
