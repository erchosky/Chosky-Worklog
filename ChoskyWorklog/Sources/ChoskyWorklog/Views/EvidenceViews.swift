import AppKit
import SwiftUI
import WebKit

struct ScreenshotGalleryView: View {
    @EnvironmentObject private var sessions: SessionManager
    private let columns = [GridItem(.adaptive(minimum: 210, maximum: 300), spacing: 14)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(sessions.screenshots.filter { $0.deletedAt == nil }) { screenshot in
                    ScreenshotCell(record: screenshot)
                }
            }
            .padding(24)
        }
        .overlay {
            if sessions.screenshots.filter({ $0.deletedAt == nil }).isEmpty {
                ContentUnavailableView(
                    "No hay capturas",
                    systemImage: "photo.on.rectangle.angled",
                    description: Text("Solo se realizan durante una sesión activa y nunca con la pantalla bloqueada.")
                )
            }
        }
    }
}

struct ScreenshotCell: View {
    @EnvironmentObject private var sessions: SessionManager
    let record: ScreenshotRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Group {
                if let path = record.thumbnailPath,
                   let image = NSImage(contentsOf: ProductConfig.appSupportURL.appendingPathComponent(path)) {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Rectangle().fill(.quaternary).overlay {
                        Image(systemName: "photo").font(.largeTitle)
                    }
                }
            }
            .frame(height: 145)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(record.capturedAt.formatted(date: .omitted, time: .standard))
                .font(.headline)
            Text(record.activeApplication ?? "Aplicación no disponible")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Button("Mostrar") {
                    NSWorkspace.shared.activateFileViewerSelecting([
                        ProductConfig.appSupportURL.appendingPathComponent(record.relativePath)
                    ])
                }
                Spacer()
                Button("Eliminar", role: .destructive) {
                    sessions.deleteScreenshot(record)
                }
            }
            .buttonStyle(.borderless)
        }
        .padding(10)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ActivityWatchPanel: View {
    @EnvironmentObject private var engine: ActivityWatchSupervisor

    var body: some View {
        Group {
            if engine.serverStatus == .running {
                LocalWebView(url: URL(string: "http://127.0.0.1:\(ProductConfig.activityWatchPort)/")!)
            } else {
                ContentUnavailableView {
                    Label("ActivityWatch no está disponible", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(engine.lastError ?? "El motor local está detenido.")
                } actions: {
                    Button("Reiniciar motor") { engine.restart() }
                }
            }
        }
    }
}

struct LocalWebView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.load(URLRequest(url: url))
        return view
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}
}

struct DeliverablesView: View {
    @EnvironmentObject private var sessions: SessionManager
    @State private var title = ""
    @State private var details = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Registrar un resultado").font(.title2.bold())
            TextField("Resultado realizado", text: $title)
            TextField("Detalles, archivos o enlaces", text: $details, axis: .vertical)
                .lineLimit(3...8)
            Button("Añadir resultado") {
                sessions.addDeliverable(title: title, details: details)
                title = ""
                details = ""
            }
            .buttonStyle(.borderedProminent)
            .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            Text("Los resultados se redactan manualmente. La aplicación no usa IA externa ni inventa entregables.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(28)
    }
}

struct ReportsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("Informe mensual").font(.title2.bold())
            Text("Genera simultáneamente PDF, HTML autocontenido, CSV, JSON y ZIP con manifiesto SHA‑256.")
                .foregroundStyle(.secondary)
            Button("Generar informe de este mes", systemImage: "doc.badge.gearshape") {
                model.exportCurrentMonth()
            }
            .buttonStyle(.borderedProminent)
            if let export = model.lastExport {
                GroupBox("Última exportación") {
                    VStack(alignment: .leading, spacing: 10) {
                        FileLink(label: "PDF", url: export.pdf)
                        FileLink(label: "HTML", url: export.html)
                        FileLink(label: "CSV", url: export.csv)
                        FileLink(label: "JSON", url: export.json)
                        FileLink(label: "ZIP", url: export.zip)
                    }
                    .padding(6)
                }
            }
            Spacer()
        }
        .padding(28)
    }
}

struct FileLink: View {
    let label: String
    let url: URL

    var body: some View {
        Button {
            NSWorkspace.shared.open(url)
        } label: {
            Label(label, systemImage: "doc")
        }
        .buttonStyle(.link)
    }
}

struct SharingView: View {
    @EnvironmentObject private var sharing: SharingServer

    var body: some View {
        Form {
            Section {
                Toggle(
                    "Permitir acceso compartido",
                    isOn: Binding(
                        get: { sharing.masterEnabled },
                        set: { $0 ? sharing.enable() : sharing.revokeAll() }
                    )
                )
                Toggle("Solo este Mac", isOn: $sharing.localOnly)
                    .disabled(sharing.masterEnabled)
                LabeledContent("Estado", value: sharing.status)
                if let expiresAt = sharing.expiresAt {
                    LabeledContent("Caducidad", value: expiresAt.formatted())
                }
                if let url = sharing.shareURL {
                    Text(url.absoluteString)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                    Button("Copiar enlace") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(url.absoluteString, forType: .string)
                    }
                }
                Button("Revocar todo inmediatamente", role: .destructive) {
                    sharing.revokeAll()
                }
                .disabled(!sharing.masterEnabled)
            } header: {
                Text("Interruptor maestro")
            } footer: {
                Text("Desactivado por defecto. Al revocar se cierran conexiones, se invalida el token y se detiene el listener.")
            }
            Section("Permisos de solo lectura") {
                Toggle("Ver cronómetro", isOn: $sharing.permissions.liveTimer)
                Toggle("Ver resumen de hoy", isOn: $sharing.permissions.todaySummary)
                Toggle("Ver sesiones finalizadas", isOn: $sharing.permissions.finishedSessions)
                Toggle("Ver historial anterior a hoy", isOn: $sharing.permissions.oldHistory)
                Toggle("Ver capturas", isOn: $sharing.permissions.screenshots)
                    .disabled(true)
                Toggle("Ver títulos de ventana", isOn: $sharing.permissions.windowTitles)
                    .disabled(true)
                Toggle("Ver tarifas", isOn: $sharing.permissions.rates)
                    .disabled(true)
                Toggle("Permitir descargas", isOn: $sharing.permissions.downloads)
                    .disabled(true)
                Text("Capturas, títulos, tarifas y descargas todavía no se publican en el panel v0.1.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}
