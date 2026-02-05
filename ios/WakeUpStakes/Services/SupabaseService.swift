import Foundation
import Combine

// MARK: - Supabase Configuration
enum SupabaseConfig {
    static let url = "YOUR_SUPABASE_URL"
    static let anonKey = "YOUR_SUPABASE_ANON_KEY"
}

// MARK: - Supabase Error
enum SupabaseError: LocalizedError {
    case networkError(Error)
    case decodingError(Error)
    case authError(String)
    case notFound
    case unauthorized
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .decodingError(let error):
            return "Data error: \(error.localizedDescription)"
        case .authError(let message):
            return message
        case .notFound:
            return "Resource not found"
        case .unauthorized:
            return "Please sign in to continue"
        case .unknown(let message):
            return message
        }
    }
}

// MARK: - Auth Response
struct AuthResponse: Codable {
    let accessToken: String
    let refreshToken: String
    let user: User

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case user
    }
}

// MARK: - Supabase Service
class SupabaseService: ObservableObject {
    static let shared = SupabaseService()

    @Published var currentUser: User?
    @Published var isAuthenticated = false

    private var accessToken: String? {
        didSet {
            UserDefaults.standard.set(accessToken, forKey: "supabase_access_token")
        }
    }

    private var refreshToken: String? {
        didSet {
            UserDefaults.standard.set(refreshToken, forKey: "supabase_refresh_token")
        }
    }

    private let baseURL: URL
    private let headers: [String: String]
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    private init() {
        self.baseURL = URL(string: SupabaseConfig.url)!
        self.headers = [
            "apikey": SupabaseConfig.anonKey,
            "Content-Type": "application/json"
        ]

        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)

            let formatters = [
                ISO8601DateFormatter(),
                {
                    let f = DateFormatter()
                    f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSS"
                    f.timeZone = TimeZone(identifier: "UTC")
                    return f
                }(),
                {
                    let f = DateFormatter()
                    f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
                    f.timeZone = TimeZone(identifier: "UTC")
                    return f
                }(),
                {
                    let f = DateFormatter()
                    f.dateFormat = "HH:mm:ss"
                    return f
                }()
            ] as [Any]

            for formatter in formatters {
                if let iso = formatter as? ISO8601DateFormatter,
                   let date = iso.date(from: dateString) {
                    return date
                }
                if let df = formatter as? DateFormatter,
                   let date = df.date(from: dateString) {
                    return date
                }
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Cannot decode date: \(dateString)"
            )
        }

        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601

        // Load stored tokens
        self.accessToken = UserDefaults.standard.string(forKey: "supabase_access_token")
        self.refreshToken = UserDefaults.standard.string(forKey: "supabase_refresh_token")

        if accessToken != nil {
            Task {
                await loadCurrentUser()
            }
        }
    }

    // MARK: - Authentication

    func signUp(email: String, password: String, name: String?) async throws -> User {
        let body: [String: Any] = [
            "email": email,
            "password": password,
            "data": ["name": name ?? ""]
        ]

        let url = baseURL.appendingPathComponent("auth/v1/signup")
        let response: AuthResponse = try await request(url: url, method: "POST", body: body)

        self.accessToken = response.accessToken
        self.refreshToken = response.refreshToken
        self.currentUser = response.user
        self.isAuthenticated = true

        // Create user record in users table
        try await createUserRecord(user: response.user, name: name)

        return response.user
    }

    func signIn(email: String, password: String) async throws -> User {
        let body: [String: String] = [
            "email": email,
            "password": password
        ]

        let url = baseURL.appendingPathComponent("auth/v1/token")
            .appending(queryItems: [URLQueryItem(name: "grant_type", value: "password")])

        let response: AuthResponse = try await request(url: url, method: "POST", body: body)

        self.accessToken = response.accessToken
        self.refreshToken = response.refreshToken
        self.currentUser = response.user
        self.isAuthenticated = true

        return response.user
    }

    func signOut() {
        self.accessToken = nil
        self.refreshToken = nil
        self.currentUser = nil
        self.isAuthenticated = false
        UserDefaults.standard.removeObject(forKey: "supabase_access_token")
        UserDefaults.standard.removeObject(forKey: "supabase_refresh_token")
    }

    @MainActor
    private func loadCurrentUser() async {
        guard accessToken != nil else { return }

        do {
            let url = baseURL.appendingPathComponent("auth/v1/user")
            let user: User = try await request(url: url, method: "GET")
            self.currentUser = user
            self.isAuthenticated = true
        } catch {
            signOut()
        }
    }

    private func createUserRecord(user: User, name: String?) async throws {
        let record: [String: Any] = [
            "id": user.id,
            "email": user.email,
            "name": name ?? NSNull()
        ]

        let url = baseURL.appendingPathComponent("rest/v1/users")
        let _: [User] = try await request(url: url, method: "POST", body: record, preferSingle: false)
    }

    // MARK: - Alarms

    func fetchAlarms() async throws -> [Alarm] {
        guard let userId = currentUser?.id else {
            throw SupabaseError.unauthorized
        }

        let url = baseURL.appendingPathComponent("rest/v1/alarms")
            .appending(queryItems: [
                URLQueryItem(name: "user_id", value: "eq.\(userId)"),
                URLQueryItem(name: "order", value: "time.asc")
            ])

        return try await request(url: url, method: "GET")
    }

    func createAlarm(_ alarm: Alarm) async throws -> Alarm {
        let url = baseURL.appendingPathComponent("rest/v1/alarms")

        let body: [String: Any] = [
            "id": alarm.id,
            "user_id": alarm.userId,
            "time": formatTime(alarm.time),
            "days": alarm.days.map { $0.rawValue },
            "is_active": alarm.isActive,
            "stake_amount": NSDecimalNumber(decimal: alarm.stakeAmount).doubleValue,
            "escalation_enabled": alarm.escalationEnabled,
            "escalation_multiplier": alarm.escalationMultiplier,
            "daily_cap": alarm.dailyCap.map { NSDecimalNumber(decimal: $0).doubleValue } ?? NSNull()
        ]

        let alarms: [Alarm] = try await request(url: url, method: "POST", body: body, preferSingle: false)
        return alarms.first ?? alarm
    }

    func updateAlarm(_ alarm: Alarm) async throws -> Alarm {
        let url = baseURL.appendingPathComponent("rest/v1/alarms")
            .appending(queryItems: [URLQueryItem(name: "id", value: "eq.\(alarm.id)")])

        let body: [String: Any] = [
            "time": formatTime(alarm.time),
            "days": alarm.days.map { $0.rawValue },
            "is_active": alarm.isActive,
            "stake_amount": NSDecimalNumber(decimal: alarm.stakeAmount).doubleValue,
            "escalation_enabled": alarm.escalationEnabled,
            "escalation_multiplier": alarm.escalationMultiplier,
            "daily_cap": alarm.dailyCap.map { NSDecimalNumber(decimal: $0).doubleValue } ?? NSNull(),
            "updated_at": ISO8601DateFormatter().string(from: Date())
        ]

        let alarms: [Alarm] = try await request(url: url, method: "PATCH", body: body, preferSingle: false)
        return alarms.first ?? alarm
    }

    func deleteAlarm(id: String) async throws {
        let url = baseURL.appendingPathComponent("rest/v1/alarms")
            .appending(queryItems: [URLQueryItem(name: "id", value: "eq.\(id)")])

        let _: [Alarm] = try await request(url: url, method: "DELETE", preferSingle: false)
    }

    // MARK: - Alarm Events

    func recordAlarmEvent(alarmId: String, result: AlarmResult, snoozeCount: Int, totalPaid: Decimal, partnerId: String?) async throws -> AlarmEvent {
        let url = baseURL.appendingPathComponent("rest/v1/alarm_events")

        let body: [String: Any] = [
            "id": UUID().uuidString,
            "alarm_id": alarmId,
            "date": ISO8601DateFormatter().string(from: Date()),
            "result": result.rawValue,
            "snooze_count": snoozeCount,
            "total_paid": NSDecimalNumber(decimal: totalPaid).doubleValue,
            "partner_paid_to": partnerId ?? NSNull()
        ]

        let events: [AlarmEvent] = try await request(url: url, method: "POST", body: body, preferSingle: false)
        return events.first!
    }

    func fetchAlarmEvents(forDays days: Int = 30) async throws -> [AlarmEvent] {
        guard let userId = currentUser?.id else {
            throw SupabaseError.unauthorized
        }

        let startDate = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let dateString = ISO8601DateFormatter().string(from: startDate)

        let url = baseURL.appendingPathComponent("rest/v1/alarm_events")
            .appending(queryItems: [
                URLQueryItem(name: "select", value: "*,alarms!inner(user_id)"),
                URLQueryItem(name: "alarms.user_id", value: "eq.\(userId)"),
                URLQueryItem(name: "date", value: "gte.\(dateString)"),
                URLQueryItem(name: "order", value: "date.desc")
            ])

        return try await request(url: url, method: "GET")
    }

    // MARK: - Streaks

    func fetchStreak() async throws -> Streak {
        guard let userId = currentUser?.id else {
            throw SupabaseError.unauthorized
        }

        let url = baseURL.appendingPathComponent("rest/v1/streaks")
            .appending(queryItems: [
                URLQueryItem(name: "user_id", value: "eq.\(userId)"),
                URLQueryItem(name: "limit", value: "1")
            ])

        let streaks: [Streak] = try await request(url: url, method: "GET")
        return streaks.first ?? .empty
    }

    func updateStreak(wokeUp: Bool) async throws -> Streak {
        guard let userId = currentUser?.id else {
            throw SupabaseError.unauthorized
        }

        var streak = try await fetchStreak()
        let today = Calendar.current.startOfDay(for: Date())

        if wokeUp {
            if let lastWake = streak.lastWakeDate {
                let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today)!
                if Calendar.current.isDate(lastWake, inSameDayAs: yesterday) {
                    streak.currentStreak += 1
                } else if !Calendar.current.isDate(lastWake, inSameDayAs: today) {
                    streak.currentStreak = 1
                }
            } else {
                streak.currentStreak = 1
            }

            streak.longestStreak = max(streak.currentStreak, streak.longestStreak)
            streak.lastWakeDate = today
        } else {
            streak.currentStreak = 0
        }

        // Upsert streak
        let url = baseURL.appendingPathComponent("rest/v1/streaks")
            .appending(queryItems: [
                URLQueryItem(name: "on_conflict", value: "user_id")
            ])

        let body: [String: Any] = [
            "user_id": userId,
            "current_streak": streak.currentStreak,
            "longest_streak": streak.longestStreak,
            "last_wake_date": streak.lastWakeDate.map { ISO8601DateFormatter().string(from: $0) } ?? NSNull(),
            "updated_at": ISO8601DateFormatter().string(from: Date())
        ]

        let streaks: [Streak] = try await request(url: url, method: "POST", body: body, preferSingle: false)
        return streaks.first ?? streak
    }

    // MARK: - Partnerships

    func fetchPartnership() async throws -> (Partnership, Partner)? {
        guard let userId = currentUser?.id else {
            throw SupabaseError.unauthorized
        }

        let url = baseURL.appendingPathComponent("rest/v1/partnerships")
            .appending(queryItems: [
                URLQueryItem(name: "or", value: "(staker_id.eq.\(userId),partner_id.eq.\(userId))"),
                URLQueryItem(name: "status", value: "eq.active"),
                URLQueryItem(name: "limit", value: "1")
            ])

        let partnerships: [Partnership] = try await request(url: url, method: "GET")
        guard let partnership = partnerships.first else { return nil }

        let partnerId = partnership.stakerId == userId ? partnership.partnerId : partnership.stakerId
        let partner = try await fetchUser(id: partnerId)

        return (partnership, Partner(id: partner.id, email: partner.email, name: partner.name, avatarUrl: partner.avatarUrl))
    }

    func invitePartner(email: String) async throws -> Partnership {
        guard let userId = currentUser?.id else {
            throw SupabaseError.unauthorized
        }

        // Find user by email
        let partnerUrl = baseURL.appendingPathComponent("rest/v1/users")
            .appending(queryItems: [
                URLQueryItem(name: "email", value: "eq.\(email)"),
                URLQueryItem(name: "limit", value: "1")
            ])

        let users: [User] = try await request(url: partnerUrl, method: "GET")
        guard let partner = users.first else {
            throw SupabaseError.notFound
        }

        let url = baseURL.appendingPathComponent("rest/v1/partnerships")

        let body: [String: Any] = [
            "id": UUID().uuidString,
            "staker_id": userId,
            "partner_id": partner.id,
            "status": PartnershipStatus.pending.rawValue
        ]

        let partnerships: [Partnership] = try await request(url: url, method: "POST", body: body, preferSingle: false)
        return partnerships.first!
    }

    private func fetchUser(id: String) async throws -> User {
        let url = baseURL.appendingPathComponent("rest/v1/users")
            .appending(queryItems: [
                URLQueryItem(name: "id", value: "eq.\(id)"),
                URLQueryItem(name: "limit", value: "1")
            ])

        let users: [User] = try await request(url: url, method: "GET")
        guard let user = users.first else {
            throw SupabaseError.notFound
        }
        return user
    }

    // MARK: - Transactions

    func fetchTransactions(limit: Int = 50) async throws -> [Transaction] {
        guard let userId = currentUser?.id else {
            throw SupabaseError.unauthorized
        }

        let url = baseURL.appendingPathComponent("rest/v1/transactions")
            .appending(queryItems: [
                URLQueryItem(name: "or", value: "(from_user.eq.\(userId),to_user.eq.\(userId))"),
                URLQueryItem(name: "order", value: "created_at.desc"),
                URLQueryItem(name: "limit", value: "\(limit)")
            ])

        return try await request(url: url, method: "GET")
    }

    func createTransaction(toUserId: String, amount: Decimal, alarmEventId: String?) async throws -> Transaction {
        guard let userId = currentUser?.id else {
            throw SupabaseError.unauthorized
        }

        let url = baseURL.appendingPathComponent("rest/v1/transactions")

        let body: [String: Any] = [
            "id": UUID().uuidString,
            "from_user": userId,
            "to_user": toUserId,
            "amount": NSDecimalNumber(decimal: amount).doubleValue,
            "alarm_event_id": alarmEventId ?? NSNull(),
            "status": TransactionStatus.pending.rawValue
        ]

        let transactions: [Transaction] = try await request(url: url, method: "POST", body: body, preferSingle: false)
        return transactions.first!
    }

    // MARK: - Network Helpers

    private func request<T: Decodable>(
        url: URL,
        method: String,
        body: Any? = nil,
        preferSingle: Bool = true
    ) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = method

        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        if let token = accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if preferSingle {
            request.setValue("application/vnd.pgrst.object+json", forHTTPHeaderField: "Accept")
        }

        if method == "POST" || method == "PATCH" {
            request.setValue("return=representation", forHTTPHeaderField: "Prefer")
        }

        if let body = body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SupabaseError.unknown("Invalid response")
        }

        switch httpResponse.statusCode {
        case 200...299:
            if data.isEmpty {
                if let empty = [] as? T {
                    return empty
                }
                throw SupabaseError.decodingError(NSError(domain: "", code: 0, userInfo: [NSLocalizedDescriptionKey: "Empty response"]))
            }
            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                throw SupabaseError.decodingError(error)
            }
        case 401:
            throw SupabaseError.unauthorized
        case 404:
            throw SupabaseError.notFound
        default:
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let message = errorJson["message"] as? String {
                throw SupabaseError.unknown(message)
            }
            throw SupabaseError.unknown("Request failed with status \(httpResponse.statusCode)")
        }
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}

// MARK: - URL Extension
extension URL {
    func appending(queryItems: [URLQueryItem]) -> URL {
        var components = URLComponents(url: self, resolvingAgainstBaseURL: true)!
        var existingItems = components.queryItems ?? []
        existingItems.append(contentsOf: queryItems)
        components.queryItems = existingItems
        return components.url!
    }
}
