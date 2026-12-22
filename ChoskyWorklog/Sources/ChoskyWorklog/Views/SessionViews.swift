import SwiftUI

extension SessionManager {
    func project(of session: SessionRecord) -> ProjectRecord? {
        projects.first { $0.id == session.projectID }
    }

    func color(of session: SessionRecord) -> Color {
        project(of: session).map { Color(hex: $0.color) } ?? .secondary
    }

    func title(of session: SessionRecord) -> String {
        if !session.description.isEmpty { return session.description }
        return tasks.first { $0.id == session.taskID }?.name ?? "Sesión"
    }
}

struct SessionRow: View {
    @EnvironmentObject private var sessions: SessionManager
    let session: SessionRecord

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 2)
                .fill(sessions.color(of: session))
                .frame(width: 4, height: 34)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(sessions.title(of: session))
                    .font(.headline)
                    .lineLimit(1)
                Text(details)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if session.state != .finished {
                Label(session.state.label, systemImage: session.state == .running ? "record.circle" : "circle.dashed")
                    .font(.callout)
            }
            Text(session.elapsed.worklogDuration)
                .font(.title3)
                .monospacedDigit()
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }

    private var details: String {
        let start = session.startedAt.formatted(date: .omitted, time: .shortened)
        let end = session.endedAt?.formatted(date: .omitted, time: .shortened) ?? "ahora"
        let project = sessions.project(of: session)?.name
        return ["\(start) – \(end)", project].compactMap { $0 }.joined(separator: " · ")
    }
}

struct ActiveSessionView: View {
    @EnvironmentObject private var sessions: SessionManager
    @Binding var showStart: Bool
    @State private var selectedTask: UUID?

    var body: some View {
        Group {
            if let session = sessions.activeSession {
                ScrollView {
                    VStack(alignment: .leading, spacing: 25) {
                        Text(session.elapsed.worklogDuration)
                            .font(.system(size: 54, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                        VStack(alignment: .leading, spacing: 4) {
                            Text(sessions.title(of: session)).font(.title3.bold())
                            Text([session.state.label, sessions.project(of: session)?.name]
                                .compactMap { $0 }
                                .joined(separator: " · "))
                                .foregroundStyle(.secondary)
                        }
                        HStack {
                            MetricTile(title: "Activo", value: session.activeSeconds.worklogDuration, symbol: "hand.tap")
                            MetricTile(title: "Ausente", value: session.afkSeconds.worklogDuration, symbol: "moon")
                            MetricTile(title: "Pausado", value: session.pausedSeconds.worklogDuration, symbol: "pause")
                            MetricTile(title: "Capturas", value: "\(session.screenshotCount)", symbol: "camera")
                        }
                        Picker("Cambiar de tarea", selection: $selectedTask) {
                            ForEach(sessions.tasks(for: session.projectID)) {
                                Text($0.name).tag($0.id as UUID?)
                            }
                        }
                        .onChange(of: selectedTask) {
                            if let selectedTask, selectedTask != session.taskID {
                                sessions.switchTask(to: selectedTask)
                            }
                        }
                        HStack {
                            if session.state == .running {
                                Button("Pausar", systemImage: "pause.fill") { sessions.pause() }
                                Button("Pausa de privacidad", systemImage: "eye.slash") {
                                    sessions.togglePrivacyPause()
                                }
                            } else {
                                Button("Reanudar", systemImage: "play.fill") { sessions.resume() }
                            }
                            Button("Capturar ahora", systemImage: "camera") {
                                sessions.screenshotService.captureNow()
                            }
                            .disabled(
                                session.state != .running
                                    || !sessions.screenshotService.enabled
                            )
                            Button("Finalizar", systemImage: "stop.fill", role: .destructive) {
                                sessions.finish()
                            }
                        }
                        .buttonStyle(.bordered)
                        if sessions.screenshotService.showApproximateTime,
                           let nextCapture = sessions.screenshotService.nextApproximateCapture {
                            Label(
                                "Próxima captura aproximadamente \(nextCapture.formatted(date: .omitted, time: .shortened))",
                                systemImage: "clock.badge"
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .padding(30)
                }
                .onAppear { selectedTask = session.taskID }
            } else {
                ContentUnavailableView {
                    Label("No hay una sesión activa", systemImage: "timer")
                } description: {
                    Text("Selecciona cliente, proyecto y tarea para comenzar.")
                } actions: {
                    Button("Iniciar trabajo") { showStart = true }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
    }
}

struct HistoryView: View {
    @EnvironmentObject private var sessions: SessionManager
    @State private var search = ""

    private var days: [(day: Date, sessions: [SessionRecord])] {
        let query = search.trimmingCharacters(in: .whitespaces)
        let matches = sessions.sessions.filter { session in
            query.isEmpty
                || sessions.title(of: session).localizedStandardContains(query)
                || (sessions.project(of: session)?.name.localizedStandardContains(query) ?? false)
                || session.tags.contains { $0.localizedStandardContains(query) }
        }
        return Dictionary(grouping: matches) { Calendar.current.startOfDay(for: $0.startedAt) }
            .map { (day: $0.key, sessions: $0.value) }
            .sorted { $0.day > $1.day }
    }

    var body: some View {
        let days = days
        List {
            ForEach(days, id: \.day) { day in
                Section {
                    ForEach(day.sessions) { SessionRow(session: $0) }
                } header: {
                    HStack {
                        Text(day.day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                        Spacer()
                        Text(TimeBreakdown(day.sessions).elapsed.worklogDuration).monospacedDigit()
                    }
                }
            }
        }
        .searchable(text: $search, prompt: "Buscar por tarea, proyecto o etiqueta")
        .overlay {
            if sessions.sessions.isEmpty {
                ContentUnavailableView(
                    "Sin historial",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Las sesiones que termines aparecerán aquí, agrupadas por día.")
                )
            } else if days.isEmpty {
                ContentUnavailableView.search(text: search)
            }
        }
    }
}

struct CalendarSummaryView: View {
    @EnvironmentObject private var sessions: SessionManager
    @State private var date = Date()

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            DatePicker("Día", selection: $date, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .frame(maxWidth: 380)
            Divider()
            let selected = sessions.sessions.filter { Calendar.current.isDate($0.startedAt, inSameDayAs: date) }
            Text("\(selected.count) sesiones · \(selected.reduce(0) { $0 + $1.elapsed }.worklogDuration)")
                .font(.title2.bold())
            ForEach(selected) { SessionRow(session: $0) }
            Spacer()
        }
        .padding(28)
    }
}
