import SwiftUI

enum SidebarDestination: String, CaseIterable, Identifiable {
    case today = "Hoy"
    case active = "Sesión activa"
    case history = "Historial"
    case calendar = "Calendario"
    case clients = "Clientes y proyectos"
    case screenshots = "Capturas"
    case activity = "Actividad"
    case deliverables = "Resultados"
    case reports = "Informes"
    case sharing = "Compartir"
    case privacy = "Privacidad"
    case storage = "Almacenamiento"
    case permissions = "Permisos"
    case diagnostics = "Diagnóstico"
    case settings = "Ajustes"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .today: "sun.max"
        case .active: "timer"
        case .history: "clock.arrow.circlepath"
        case .calendar: "calendar"
        case .clients: "folder"
        case .screenshots: "photo.on.rectangle"
        case .activity: "waveform.path.ecg.rectangle"
        case .deliverables: "checkmark.seal"
        case .reports: "doc.richtext"
        case .sharing: "person.2"
        case .privacy: "hand.raised"
        case .storage: "internaldrive"
        case .permissions: "checkmark.shield"
        case .diagnostics: "stethoscope"
        case .settings: "gearshape"
        }
    }

    static let groups: [(title: String, items: [SidebarDestination])] = [
        ("Trabajo", [.today, .active, .history, .calendar, .clients]),
        ("Evidencias", [.screenshots, .activity, .deliverables, .reports, .sharing]),
        ("Sistema", [.privacy, .storage, .permissions, .diagnostics, .settings])
    ]
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var sessions: SessionManager
    @State private var selection: SidebarDestination? = .today
    @State private var showStart = false

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(SidebarDestination.groups, id: \.title) { group in
                    Section(group.title) {
                        ForEach(group.items) { item in
                            Label(item.rawValue, systemImage: item.symbol)
                                .tag(item)
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 205, ideal: 225)
            .safeAreaInset(edge: .bottom) {
                sessionControl
                    .padding()
                    .background(.bar)
            }
        } detail: {
            detail
                .navigationTitle(selection?.rawValue ?? ProductConfig.name)
                .toolbar {
                    ToolbarItemGroup {
                        EngineStatusLabel()
                        if sessions.activeSession == nil {
                            Button("Iniciar trabajo", systemImage: "play.fill") {
                                showStart = true
                            }
                            .keyboardShortcut("n", modifiers: [.command])
                        }
                    }
                }
        }
        .sheet(isPresented: $showStart) {
            StartSessionView(isPresented: $showStart)
                .environmentObject(sessions)
        }
        .alert(
            "Atención",
            isPresented: Binding(
                get: { sessions.lastError != nil },
                set: { if !$0 { sessions.clearError() } }
            )
        ) {
            Button("Aceptar") { sessions.clearError() }
        } message: {
            Text(sessions.lastError ?? "")
        }
        .alert(
            "Operación",
            isPresented: Binding(
                get: { model.operationMessage != nil },
                set: { if !$0 { model.operationMessage = nil } }
            )
        ) {
            Button("Aceptar") { model.operationMessage = nil }
        } message: {
            Text(model.operationMessage ?? "")
        }
        .overlay(alignment: .top) {
            if sessions.recoverySession != nil {
                RecoveryBanner()
                    .padding()
            }
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch selection ?? .today {
        case .today: TodayView()
        case .active: ActiveSessionView(showStart: $showStart)
        case .history: HistoryView()
        case .calendar: CalendarSummaryView()
        case .clients: ClientsProjectsView()
        case .screenshots: ScreenshotGalleryView()
        case .activity: ActivityWatchPanel()
        case .deliverables: DeliverablesView()
        case .reports: ReportsView()
        case .sharing: SharingView()
        case .privacy: PrivacyView()
        case .storage: StorageView()
        case .permissions: PermissionsView()
        case .diagnostics: DiagnosticsView()
        case .settings: SettingsView()
        }
    }

    @ViewBuilder
    private var sessionControl: some View {
        if let active = sessions.activeSession {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: active.state == .running ? "record.circle" : "pause.circle")
                    Text(active.elapsed.worklogDuration)
                        .monospacedDigit()
                        .font(.headline)
                    Spacer()
                }
                HStack {
                    if active.state == .running {
                        Button("Pausar") { sessions.pause() }
                    } else {
                        Button("Reanudar") { sessions.resume() }
                    }
                    Button("Finalizar", role: .destructive) { sessions.finish() }
                }
                .buttonStyle(.borderless)
            }
        } else {
            Button("Iniciar trabajo") { showStart = true }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
        }
    }
}

struct EngineStatusLabel: View {
    @EnvironmentObject private var engine: ActivityWatchSupervisor

    var body: some View {
        Label(engine.serverStatus.rawValue, systemImage: symbol)
            .font(.caption)
            .foregroundStyle(engine.serverStatus == .running ? Color.secondary : Color.orange)
            .help("Motor ActivityWatch: \(engine.serverStatus.rawValue)")
    }

    private var symbol: String {
        engine.serverStatus == .running ? "checkmark.circle" : "exclamationmark.triangle"
    }
}

struct RecoveryBanner: View {
    @EnvironmentObject private var sessions: SessionManager

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.clockwise.circle.fill")
            VStack(alignment: .leading) {
                Text("Sesión incompleta detectada").font(.headline)
                Text("El tiempo desde el cierre no se ha atribuido como actividad.")
                    .font(.caption)
            }
            Spacer()
            Button("Continuar") { sessions.recoverContinue() }
            Button("Finalizar") { sessions.recoverFinish() }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .shadow(radius: 8)
    }
}
