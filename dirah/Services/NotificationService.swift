import Foundation
import UserNotifications

/// Local reminders only. Nothing leaves the phone.
protocol NotificationScheduling: Sendable {
    func requestPermission() async -> Bool
    func setEveningTicket(enabled: Bool) async
    func scheduleNudge(for challenge: Challenge) async
    func cancelNudge(for challengeID: String) async
    /// Call whenever the app opens or its language changes: skips tonight's
    /// ticket (they're already here) and rewrites waiting reminders in the app's language.
    func refresh(eveningTicket: Bool, inProgress: [Challenge]) async
}

struct LocalNotificationService: NotificationScheduling {
    /// The evening ticket is fixed at 7 pm, so people never have to pick a time.
    static let eveningHour = 19
    static let nudgeDelay: TimeInterval = 2 * 24 * 60 * 60
    /// Evenings booked ahead. Each app visit books them again, so someone who
    /// stops opening dirah stops hearing from it after a week.
    static let eveningsAhead = 7

    private var center: UNUserNotificationCenter { .current() }
    private let eveningPrefix = "dirah.evening"

    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Books the next evenings at 7 pm, starting tomorrow: calling this means
    /// people are in the app today, so tonight's ticket would be noise.
    func setEveningTicket(enabled: Bool) async {
        let pending = await center.pendingNotificationRequests().map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: pending.filter { $0.hasPrefix(eveningPrefix) })
        guard enabled else { return }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        for day in 1...Self.eveningsAhead {
            guard let date = calendar.date(byAdding: .day, value: day, to: today) else { continue }
            var time = calendar.dateComponents([.year, .month, .day], from: date)
            time.hour = Self.eveningHour
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "\(eveningPrefix).\(day)", content: eveningContent(), trigger: trigger))
        }
    }

    func refresh(eveningTicket: Bool, inProgress: [Challenge]) async {
        await setEveningTicket(enabled: eveningTicket)

        // Waiting reminders keep their time, but take the app's current language.
        // A reminder whose challenge is no longer in progress is dropped.
        for request in await center.pendingNotificationRequests() where request.identifier.hasPrefix("dirah.nudge.") {
            center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
            guard let challenge = inProgress.first(where: { nudgeID($0.id) == request.identifier }),
                  let fireDate = (request.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate()
            else { continue }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(60, fireDate.timeIntervalSinceNow), repeats: false)
            try? await center.add(UNNotificationRequest(identifier: request.identifier, content: nudgeContent(challenge), trigger: trigger))
        }
    }

    func scheduleNudge(for challenge: Challenge) async {
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: Self.nudgeDelay, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: nudgeID(challenge.id), content: nudgeContent(challenge), trigger: trigger))
    }

    func cancelNudge(for challengeID: String) async {
        center.removePendingNotificationRequests(withIdentifiers: [nudgeID(challengeID)])
    }

    // MARK: - Content

    // In the app's language, not the phone's, since people pick it inside dirah.
    private func eveningContent() -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = AppLanguage.isArabic ? "تذكرة الليلة جاهزة" : "Tonight's ticket is ready"
        content.body = AppLanguage.isArabic ? "هزّ جوالك وتطلع لك." : "Shake your phone to print it."
        content.sound = .default
        return content
    }

    private func nudgeContent(_ challenge: Challenge) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = AppLanguage.isArabic ? "«\(challenge.title.text)» ينتظرك" : "\(challenge.title.text) is waiting"
        content.body = AppLanguage.isArabic ? "كمّل من حيث وقفت، باقي لك كم خطوة." : "Pick up where you left off. A few steps are left."
        content.sound = .default
        return content
    }

    private func nudgeID(_ id: String) -> String { "dirah.nudge.\(id)" }
}

/// Does nothing. Used by previews and tests.
struct SilentNotificationService: NotificationScheduling {
    func requestPermission() async -> Bool { true }
    func setEveningTicket(enabled: Bool) async {}
    func scheduleNudge(for challenge: Challenge) async {}
    func cancelNudge(for challengeID: String) async {}
    func refresh(eveningTicket: Bool, inProgress: [Challenge]) async {}
}
