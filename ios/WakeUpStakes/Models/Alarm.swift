import Foundation

struct Alarm: Codable, Identifiable {
    let id: String
    let userId: String
    var time: Date
    var days: [Weekday]
    var isActive: Bool
    var stakeAmount: Decimal
    var escalationEnabled: Bool
    var escalationMultiplier: Double
    var dailyCap: Decimal?
    let createdAt: Date
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case time
        case days
        case isActive = "is_active"
        case stakeAmount = "stake_amount"
        case escalationEnabled = "escalation_enabled"
        case escalationMultiplier = "escalation_multiplier"
        case dailyCap = "daily_cap"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm"
        return formatter.string(from: time)
    }

    var periodString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "a"
        return formatter.string(from: time).lowercased()
    }

    var hour: Int {
        Calendar.current.component(.hour, from: time)
    }

    var minute: Int {
        Calendar.current.component(.minute, from: time)
    }

    var daysDescription: String {
        if days.count == 7 {
            return "Every day"
        } else if days == Weekday.weekdays {
            return "Weekdays"
        } else if days == Weekday.weekends {
            return "Weekends"
        } else {
            return days.map { $0.shortName }.joined(separator: ", ")
        }
    }

    func isScheduledFor(_ date: Date) -> Bool {
        let weekday = Calendar.current.component(.weekday, from: date)
        return days.contains { $0.calendarValue == weekday }
    }

    static let preview = Alarm(
        id: "alarm-preview",
        userId: "user-id",
        time: Calendar.current.date(bySettingHour: 6, minute: 30, second: 0, of: Date())!,
        days: Weekday.weekdays,
        isActive: true,
        stakeAmount: 5.00,
        escalationEnabled: true,
        escalationMultiplier: 1.5,
        dailyCap: 20.00,
        createdAt: Date(),
        updatedAt: Date()
    )
}

enum Weekday: Int, Codable, CaseIterable, Identifiable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    var id: Int { rawValue }

    var calendarValue: Int { rawValue }

    var name: String {
        switch self {
        case .sunday: return "Sunday"
        case .monday: return "Monday"
        case .tuesday: return "Tuesday"
        case .wednesday: return "Wednesday"
        case .thursday: return "Thursday"
        case .friday: return "Friday"
        case .saturday: return "Saturday"
        }
    }

    var shortName: String {
        String(name.prefix(3))
    }

    var initial: String {
        String(name.prefix(1))
    }

    static let weekdays: [Weekday] = [.monday, .tuesday, .wednesday, .thursday, .friday]
    static let weekends: [Weekday] = [.saturday, .sunday]
}
