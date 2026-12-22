import AppKit
import ApplicationServices
import SwiftUI

struct PrivacyView: View {
    @EnvironmentObject private var sessions: SessionManager
    @EnvironmentObject private var engine: ActivityWatchSupervisor

    var body: some View {
        Form {
            Section("Capturas") {
                Toggle(
                    "Capturas automáticas",
                    isOn: Binding(
                        get: { sessions.screenshotService.enabled },
                        set: { sessions.screenshotService.setEnabled($0) }
                    )
                )
                Toggle(
                    "Mostrar hora aproximada",
                    isOn: Binding(
                        get: { sessions.screenshotService.showApproximateTime },
                        set: { sessions.screenshotService.showApproximateTime = $0 }
                    )
                )
                Stepper(
                    "Intervalo mínimo: \(sessions.screenshotService.minimumMinutes) min",
                    value: Binding(
                        get: { sessions.screenshotService.minimumMinutes },
                        set: { sessions.screenshotService.setMinimumMinutes($0) }
                    ),
                    in: 1...60
                )
                Stepper(
                    "Intervalo máximo: \(sessions.screenshotService.maximumMinutes) min",
                    value: Binding(
                        get: { sessions.screenshotService.maximumMinutes },
                        set: { sessions.screenshotService.setMaximumMinutes($0) }
                    ),
                    in: sessions.screenshotService.minimumMinutes...120
                )
                Button("Saltar siguiente captura") { sessions.screenshotService.skipNext() }
            }
            Section("Seguimiento") {
                Toggle("Modo ActivityWatch continuo", isOn: $engine.continuousMode)
                Text("El modo estricto es el predeterminado: los watchers se detienen fuera de una sesión y durante las pausas.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section {
                Text("No se registran teclas concretas, audio, cámara ni OCR. No existe telemetría ni envío externo.")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

struct StorageView: View {
    @EnvironmentObject private var model: AppModel
    @State private var includeScreenshots = true

    var body: some View {
        Form {
            Section("Datos") {
                LabeledContent("Ruta", value: ProductConfig.appSupportURL.path)
                LabeledContent("Sesiones", value: "\(model.sessions.sessions.count)")
                LabeledContent("Capturas", value: "\(model.sessions.screenshots.count)")
                Button("Abrir en Finder") { NSWorkspace.shared.open(ProductConfig.appSupportURL) }
            }
            Section("Copia de seguridad") {
                Toggle("Incluir capturas", isOn: $includeScreenshots)
                Button("Crear y verificar backup") {
                    model.createBackup(includeScreenshots: includeScreenshots)
                }
                if let backup = model.lastBackup {
                    FileLink(label: backup.archive.lastPathComponent, url: backup.archive)
                    Text("SHA-256: \(backup.checksum)")
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

struct PermissionsView: View {
    @EnvironmentObject private var sessions: SessionManager
    @State private var screenPermission = CGPreflightScreenCaptureAccess()
    @State private var accessibility = AXIsProcessTrusted()

    var body: some View {
        Form {
            PermissionRow(
                title: "Grabación de pantalla",
                granted: screenPermission,
                detail: "Necesaria únicamente para capturas de evidencia."
            ) {
                screenPermission = sessions.screenshotService.requestPermission()
            }
            PermissionRow(
                title: "Accesibilidad",
                granted: accessibility,
                detail: "Permite a ActivityWatch obtener títulos de ventanas."
            ) {
                accessibility = AXIsProcessTrustedWithOptions(
                    ["AXTrustedCheckOptionPrompt": true] as CFDictionary
                )
            }
            Button("Volver a comprobar") {
                screenPermission = CGPreflightScreenCaptureAccess()
                accessibility = AXIsProcessTrusted()
            }
            Text("Si falta un permiso, el cronómetro sigue funcionando. La aplicación no finge que la captura o los títulos estén disponibles.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .padding()
    }
}

struct PermissionRow: View {
    let title: String
    let granted: Bool
    let detail: String
    let action: () -> Void

    var body: some View {
        Section {
            LabeledContent {
                Text(granted ? "Concedido" : "Pendiente")
            } label: {
                Label(title, systemImage: granted ? "checkmark.circle" : "exclamationmark.triangle")
            }
            Text(detail).font(.caption).foregroundStyle(.secondary)
            if !granted { Button("Solicitar permiso", action: action) }
        }
    }
}

struct DiagnosticsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var engine: ActivityWatchSupervisor
    @EnvironmentObject private var sharing: SharingServer
    @State private var integrity = "Sin comprobar"

    var body: some View {
        Form {
            Section("Aplicación") {
                LabeledContent("Versión", value: ProductConfig.version)
                LabeledContent("Arquitectura", value: SystemArchitecture.current)
                LabeledContent("Base de datos", value: integrity)
                LabeledContent("Ruta de datos", value: ProductConfig.appSupportURL.path)
            }
            Section("Procesos") {
                LabeledContent("Servidor", value: engine.serverStatus.rawValue)
                LabeledContent("PID servidor", value: engine.serverPID.map(String.init) ?? "—")
                LabeledContent("Watchers", value: engine.watcherPIDs.map(String.init).joined(separator: ", ").nilIfEmpty ?? "Detenidos")
                LabeledContent("Puerto", value: "127.0.0.1:\(ProductConfig.activityWatchPort)")
                LabeledContent("Compartición", value: sharing.status)
            }
            Section("Acciones") {
                Button("Comprobar integridad") {
                    integrity = (try? model.database.integrityCheck()) ?? "Error"
                }
                Button("Reiniciar ActivityWatch") { engine.restart() }
                Button("Abrir logs") { NSWorkspace.shared.open(ProductConfig.logsURL) }
                Button("Copiar diagnóstico") {
                    let text = """
                    \(ProductConfig.name) \(ProductConfig.version)
                    Arquitectura: \(SystemArchitecture.current)
                    ActivityWatch: \(engine.serverStatus.rawValue)
                    Watchers: \(engine.watcherStatus.rawValue)
                    Base de datos: \(integrity)
                    Compartición: \(sharing.status)
                    """
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var sessions: SessionManager
    @EnvironmentObject private var engine: ActivityWatchSupervisor

    var body: some View {
        Form {
            Section("General") {
                LabeledContent("Producto", value: ProductConfig.name)
                LabeledContent("Identificador", value: ProductConfig.bundleIdentifier)
                LabeledContent("Zona horaria", value: ProductConfig.timezone.identifier)
                LabeledContent("Moneda predeterminada", value: ProductConfig.defaultCurrency)
            }
            Section("ActivityWatch") {
                Toggle("Seguimiento continuo", isOn: $engine.continuousMode)
                Button("Reiniciar motor") { engine.restart() }
            }
            Section("Privacidad") {
                Toggle(
                    "Capturas",
                    isOn: Binding(
                        get: { sessions.screenshotService.enabled },
                        set: { sessions.screenshotService.setEnabled($0) }
                    )
                )
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(minWidth: 600, minHeight: 420)
    }
}

enum SystemArchitecture {
    static var current: String {
        var info = utsname()
        uname(&info)
        let mirror = Mirror(reflecting: info.machine)
        return mirror.children.reduce(into: "") { result, element in
            guard let value = element.value as? Int8, value != 0 else { return }
            result.append(Character(UnicodeScalar(UInt8(value))))
        }
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
