import AppKit
import SwiftUI

struct MenuBarContent: View {
    @EnvironmentObject private var sessions: SessionManager
    @EnvironmentObject private var engine: ActivityWatchSupervisor
    @EnvironmentObject private var sharing: SharingServer
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let session = sessions.activeSession {
                Text(session.elapsed.worklogDuration)
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(session.state.label).font(.headline)
                HStack {
                    Label(session.activeSeconds.worklogDuration, systemImage: "hand.tap")
                    Label("\(session.screenshotCount)", systemImage: "camera")
                }
                .font(.caption)
                HStack {
                    if session.state == .running {
                        Button("Pausar") { sessions.pause() }
                    } else {
                        Button("Reanudar") { sessions.resume() }
                    }
                    if session.state == .running || session.state == .privacyPaused {
                        Button("Privacidad") { sessions.togglePrivacyPause() }
                    }
                    Button("Finalizar", role: .destructive) { sessions.finish() }
                }
                Button("Capturar ahora") { sessions.screenshotService.captureNow() }
                    .disabled(
                        session.state != .running
                            || !sessions.screenshotService.enabled
                    )
            } else {
                Text("Sin sesión activa").font(.headline)
                Text("Abre el panel para iniciar trabajo.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Divider()
            Label("ActivityWatch: \(engine.serverStatus.rawValue)", systemImage: "waveform.path.ecg")
            Label("Acceso: \(sharing.status)", systemImage: "person.2")
            HStack {
                Button("Abrir panel") {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                }
                if sharing.masterEnabled {
                    Button("Revocar acceso", role: .destructive) { sharing.revokeAll() }
                }
            }
            Button("Salir completamente") { NSApp.terminate(nil) }
        }
        .padding()
        .frame(width: 330)
    }
}
