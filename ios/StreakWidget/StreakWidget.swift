import WidgetKit
import SwiftUI

// EcoCue home-screen streak widget.
//
// Data is written by the Flutter app via the home_widget plugin into the
// shared App Group UserDefaults (group.com.ecocue.health). The timeline
// refreshes hourly and at midnight so "logged today" self-corrects.
//
// Setup (one-time, in Xcode — see WIDGET_IOS_SETUP.md at the repo root):
//   1. File → New → Target… → Widget Extension, name: StreakWidget
//   2. Replace the generated StreakWidget.swift with this file
//   3. Add the App Group `group.com.ecocue.health` to BOTH Runner and the
//      StreakWidget targets (Signing & Capabilities)

private let appGroupId = "group.com.ecocue.health"

struct StreakEntry: TimelineEntry {
    let date: Date
    let streak: Int
    let todayKg: String?
    let loggedToday: Bool
}

struct StreakProvider: TimelineProvider {
    private func currentEntry() -> StreakEntry {
        let defaults = UserDefaults(suiteName: appGroupId)
        let streak = defaults?.integer(forKey: "streak") ?? 0
        let todayKg = defaults?.string(forKey: "today_kg")
        let loggedDay = defaults?.string(forKey: "logged_day")

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let loggedToday = loggedDay == formatter.string(from: Date())

        return StreakEntry(
            date: Date(),
            streak: streak,
            todayKg: loggedToday ? todayKg : nil,
            loggedToday: loggedToday
        )
    }

    func placeholder(in context: Context) -> StreakEntry {
        StreakEntry(date: Date(), streak: 7, todayKg: "8.4", loggedToday: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (StreakEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StreakEntry>) -> Void) {
        let entry = currentEntry()
        // Refresh in an hour (and the app force-reloads on every log/submit).
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct StreakWidgetView: View {
    let entry: StreakEntry

    private var statusText: String {
        if entry.loggedToday, let kg = entry.todayKg {
            return "Today: \(kg) kg CO₂e  ✓"
        }
        if entry.loggedToday {
            return "Logged today  ✓"
        }
        return "Tap to log today"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text("🔥")
                    .font(.system(size: 24))
                Text("\(entry.streak)")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("day streak")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.85))
            }
            Text(statusText)
                .font(.system(size: 13))
                .foregroundColor(Color.white.opacity(0.85))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(red: 0.18, green: 0.49, blue: 0.20),
                    Color(red: 0.11, green: 0.30, blue: 0.12),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

@main
struct StreakWidget: Widget {
    // Must match StreakWidgetService._iosWidgetKind in the Flutter app.
    let kind: String = "EcoCueStreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StreakProvider()) { entry in
            StreakWidgetView(entry: entry)
        }
        .configurationDisplayName("EcoCue Streak")
        .description("Your logging streak and today's CO₂e at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
