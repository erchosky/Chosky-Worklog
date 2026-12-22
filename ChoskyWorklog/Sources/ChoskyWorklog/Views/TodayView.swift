import Charts
import SwiftUI

struct MetricTile: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// Reparto del tiempo de un grupo de sesiones. Lo que no encaja en ninguna categoría se dice, no se reparte.
struct TimeBreakdown {
    var active: TimeInterval = 0
    var afk: TimeInterval = 0
    var paused: TimeInterval = 0
    var elapsed: TimeInterval = 0

    init(_ sessions: [SessionRecord]) {
        for session in sessions {
            active += session.activeSeconds
            afk += session.afkSeconds
            paused += session.pausedSeconds + session.suspendedSeconds
            elapsed += session.elapsed
        }
    }

    var unattributed: TimeInterval { max(0, elapsed - active - afk - paused) }
}

struct TodayView: View {
    @EnvironmentObject private var sessions: SessionManager

    private var todaySessions: [SessionRecord] {
        sessions.sessions.filter { Calendar.current.isDateInToday($0.startedAt) }
    }

    var body: some View {
        let today = todaySessions
        let breakdown = TimeBreakdown(today)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    MetricTile(title: "Registrado", value: breakdown.elapsed.worklogDuration, symbol: "clock")
                    MetricTile(title: "Activo", value: breakdown.active.worklogDuration, symbol: "hand.tap")
                    MetricTile(title: "Ausente", value: breakdown.afk.worklogDuration, symbol: "moon")
                    MetricTile(title: "Pausado", value: breakdown.paused.worklogDuration, symbol: "pause")
                }
                if !today.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Tu día").font(.title2.bold())
                        DayTimeline(sessions: today)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Sesiones de hoy").font(.title2.bold())
                    if today.isEmpty {
                        ContentUnavailableView(
                            "Todavía no hay sesiones",
                            systemImage: "clock.badge.questionmark",
                            description: Text("Inicia trabajo para registrar tiempo y actividad.")
                        )
                    } else {
                        ForEach(today) { session in
                            SessionRow(session: session)
                            if session.id != today.last?.id { Divider() }
                        }
                    }
                }
                if !sessions.sessions.isEmpty {
                    WeekChart(sessions: sessions.sessions)
                }
                Text("El tiempo activo indica presencia de actividad de entrada; no equivale por sí solo a productividad.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(28)
        }
    }
}

/// Las sesiones del día colocadas en su hora. El color es el del proyecto y el nombre va en la fila de abajo.
struct DayTimeline: View {
    @EnvironmentObject private var manager: SessionManager
    let sessions: [SessionRecord]

    var body: some View {
        let range = hours
        VStack(spacing: 6) {
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {
                    ForEach(range, id: \.self) { hour in
                        Rectangle()
                            .fill(.quaternary)
                            .frame(width: 1)
                            .offset(x: position(ofHour: Double(hour), in: range, width: geometry.size.width))
                    }
                    ForEach(sessions) { session in
                        let start = position(of: session.startedAt, in: range, width: geometry.size.width)
                        let end = position(of: session.endedAt ?? Date(), in: range, width: geometry.size.width)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(manager.color(of: session))
                            .frame(width: max(3, end - start), height: 26)
                            .offset(x: start, y: 5)
                            .help("\(manager.title(of: session)) · \(session.elapsed.worklogDuration)")
                            .accessibilityLabel("\(manager.title(of: session)), \(session.elapsed.worklogDuration)")
                    }
                }
            }
            .frame(height: 36)
            HStack {
                ForEach(range, id: \.self) { hour in
                    Text(String(format: "%02d", hour % 24))
                    if hour != range.upperBound { Spacer(minLength: 0) }
                }
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
        }
    }

    private var hours: ClosedRange<Int> {
        let calendar = Calendar.current
        let first = sessions.map { calendar.component(.hour, from: $0.startedAt) }.min() ?? 8
        let last = sessions.map { session -> Int in
            let end = session.endedAt ?? Date()
            return calendar.isDate(end, inSameDayAs: session.startedAt)
                ? calendar.component(.hour, from: end) + 1
                : 24
        }.max() ?? 18
        let lower = min(first, 16)
        return lower...min(24, max(last, lower + 8))
    }

    private func position(of date: Date, in range: ClosedRange<Int>, width: CGFloat) -> CGFloat {
        let midnight = Calendar.current.startOfDay(for: sessions.first?.startedAt ?? date)
        return position(ofHour: date.timeIntervalSince(midnight) / 3600, in: range, width: width)
    }

    private func position(ofHour hour: Double, in range: ClosedRange<Int>, width: CGFloat) -> CGFloat {
        let share = (hour - Double(range.lowerBound)) / Double(range.count - 1)
        return width * CGFloat(min(1, max(0, share)))
    }
}

/// Horas de los últimos siete días, separadas por lo que se registró de verdad.
struct WeekChart: View {
    let sessions: [SessionRecord]

    private struct Slice: Identifiable {
        let id = UUID()
        let day: Date
        let kind: String
        let hours: Double
    }

    var body: some View {
        let slices = slices
        VStack(alignment: .leading, spacing: 10) {
            Text("Últimos 7 días").font(.title2.bold())
            Chart(slices) { slice in
                BarMark(
                    x: .value("Día", slice.day, unit: .day),
                    y: .value("Horas", slice.hours),
                    width: .ratio(0.5)
                )
                .foregroundStyle(by: .value("Tipo", slice.kind))
            }
            .chartForegroundStyleScale([
                "Activo": Color.accentColor,
                "Ausente": Color.orange,
                "Pausado": Color.secondary.opacity(0.55),
                "Sin clasificar": Color.secondary.opacity(0.25)
            ])
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated).day(), centered: true)
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let hours = value.as(Double.self) { Text("\(hours.formatted()) h") }
                    }
                }
            }
            .frame(height: 190)
        }
    }

    private var slices: [Slice] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().flatMap { offset -> [Slice] in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return [] }
            let total = TimeBreakdown(sessions.filter { calendar.isDate($0.startedAt, inSameDayAs: day) })
            return [
                Slice(day: day, kind: "Activo", hours: total.active / 3600),
                Slice(day: day, kind: "Ausente", hours: total.afk / 3600),
                Slice(day: day, kind: "Pausado", hours: total.paused / 3600),
                Slice(day: day, kind: "Sin clasificar", hours: total.unattributed / 3600)
            ]
        }
    }
}

extension Color {
    init(hex: String) {
        let value = UInt64(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0x5E5CE6
        self.init(
            red: Double((value >> 16) & 0xff) / 255,
            green: Double((value >> 8) & 0xff) / 255,
            blue: Double(value & 0xff) / 255
        )
    }
}
