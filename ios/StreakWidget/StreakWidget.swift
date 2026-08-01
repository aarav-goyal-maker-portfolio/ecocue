import WidgetKit
import SwiftUI

// EcoCue home-screen streak widget.
//
// Data is written by the Flutter app via the home_widget plugin into the
// shared App Group UserDefaults (group.com.ecocue.health):
//   streak      Int      current daily-log streak
//   today_kg    String   today's total, already formatted ("8.4")
//   logged_day  String   "yyyy-MM-dd" of the last logged day
//   chart_data  String   JSON {values:[Double] (-1 = unlogged, oldest→today),
//                              labels:[String], goal: Double?}
// The timeline refreshes hourly and re-derives "logged today" from
// logged_day, so the widget self-corrects at midnight.

private let appGroupId = "group.com.ecocue.health"

struct ChartData {
    let values: [Double]
    let labels: [String]
    let goal: Double?
}

struct StreakEntry: TimelineEntry {
    let date: Date
    let streak: Int
    let todayKg: String?
    let loggedToday: Bool
    let chart: ChartData?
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

        var chart: ChartData? = nil
        if let raw = defaults?.string(forKey: "chart_data"),
           let data = raw.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let values = json["values"] as? [Double],
           let labels = json["labels"] as? [String],
           values.contains(where: { $0 >= 0 }) {
            chart = ChartData(
                values: values,
                labels: labels,
                goal: json["goal"] as? Double
            )
        }

        return StreakEntry(
            date: Date(),
            streak: streak,
            todayKg: loggedToday ? todayKg : nil,
            loggedToday: loggedToday,
            chart: chart
        )
    }

    func placeholder(in context: Context) -> StreakEntry {
        StreakEntry(
            date: Date(),
            streak: 7,
            todayKg: "8.4",
            loggedToday: true,
            chart: ChartData(
                values: [9.1, 7.6, 8.8, -1, 7.2, 8.0, 6.9],
                labels: ["M", "T", "W", "T", "F", "S", "S"],
                goal: 8.0
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (StreakEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StreakEntry>) -> Void) {
        let entry = currentEntry()
        // Refresh in an hour (and the app force-reloads on every submit).
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - Views

private let ecoTextDim = Color.white.opacity(0.85)
private let overGoalAmber = Color(red: 1.0, green: 0.79, blue: 0.34)

struct StreakInfoColumn: View {
    let entry: StreakEntry
    var compact: Bool = false

    private var statusText: String {
        if entry.loggedToday, let kg = entry.todayKg {
            return "Today: \(kg) kg ✓"
        }
        if entry.loggedToday {
            return "Logged today ✓"
        }
        return "Tap to log today"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .lastTextBaseline, spacing: 5) {
                Text("🔥")
                    .font(.system(size: compact ? 26 : 22))
                Text("\(entry.streak)")
                    .font(.system(size: compact ? 40 : 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            Text("day streak")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(ecoTextDim)
            Text(statusText)
                .font(.system(size: 12))
                .foregroundColor(ecoTextDim)
                .lineLimit(2)
                .padding(.top, compact ? 6 : 4)
        }
    }
}

struct WeekBarsChart: View {
    let chart: ChartData

    var body: some View {
        GeometryReader { geo in
            let labelZone: CGFloat = 16
            let chartH = geo.size.height - labelZone
            let n = max(chart.values.count, 1)
            let slot = geo.size.width / CGFloat(n)
            let barW = slot * 0.5
            let logged = chart.values.filter { $0 >= 0 }
            let rawMax = max(logged.max() ?? 1, chart.goal ?? 0)
            let maxVal = max(rawMax * 1.12, 0.1)

            ZStack(alignment: .topLeading) {
                // Bars + labels
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(chart.values.indices, id: \.self) { i in
                        let v = chart.values[i]
                        VStack(spacing: 4) {
                            Spacer(minLength: 0)
                            if v >= 0 {
                                let frac = min(max(v / maxVal, 0.05), 1.0)
                                let isToday = i == n - 1
                                let over = chart.goal.map { v > $0 } ?? false
                                Capsule()
                                    .fill(over
                                        ? overGoalAmber.opacity(isToday ? 1.0 : 0.8)
                                        : Color.white.opacity(isToday ? 1.0 : 0.65))
                                    .frame(width: barW, height: chartH * frac)
                            } else {
                                Circle()
                                    .fill(Color.white.opacity(0.28))
                                    .frame(width: 5, height: 5)
                                    .padding(.bottom, 2)
                            }
                            Text(i < chart.labels.count ? chart.labels[i] : "")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(Color.white.opacity(0.6))
                                .frame(height: labelZone - 4)
                        }
                        .frame(width: slot)
                    }
                }

                // Dashed goal line
                if let goal = chart.goal, goal <= maxVal {
                    let y = chartH * (1 - CGFloat(goal / maxVal))
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: geo.size.width, y: y))
                    }
                    .stroke(
                        Color.white.opacity(0.8),
                        style: StrokeStyle(lineWidth: 1.2, dash: [4, 3])
                    )
                }
            }
        }
    }
}

struct WeekDotsRow: View {
    let chart: ChartData

    var body: some View {
        HStack(spacing: 5) {
            ForEach(chart.values.indices, id: \.self) { i in
                let v = chart.values[i]
                let over = chart.goal.map { v > $0 } ?? false
                Circle()
                    .fill(v < 0
                        ? Color.white.opacity(0.25)
                        : (over ? overGoalAmber : Color.white.opacity(0.9)))
                    .frame(width: 6, height: 6)
            }
        }
    }
}

struct StreakWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: StreakEntry

    var body: some View {
        Group {
            if family == .systemSmall || entry.chart == nil {
                VStack(alignment: .leading, spacing: 8) {
                    StreakInfoColumn(entry: entry, compact: true)
                    if let chart = entry.chart {
                        WeekDotsRow(chart: chart)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 14) {
                    StreakInfoColumn(entry: entry)
                    WeekBarsChart(chart: entry.chart!)
                        .padding(.vertical, 2)
                }
            }
        }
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
        .description("Your streak, today's CO₂e, and the last 7 days.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
