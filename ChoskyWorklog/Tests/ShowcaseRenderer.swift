import AppKit
import SwiftUI

/// Dibuja las pantallas reales con sesiones inventadas y las guarda como PNG.
/// Solo se ejecuta con CFFIXED_USER_HOME apuntando a una carpeta temporal, para no abrir nunca los datos reales.
@main
@MainActor
struct ShowcaseRenderer {
    static func main() throws {
        guard CommandLine.arguments.count == 2,
              let home = ProcessInfo.processInfo.environment["CFFIXED_USER_HOME"],
              ProductConfig.appSupportURL.path.hasPrefix(URL(fileURLWithPath: home).standardizedFileURL.path + "/")
        else {
            FileHandle.standardError.write(Data("Uso: scripts/chosky/render-screens.sh <carpeta>\n".utf8))
            exit(2)
        }
        let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        NSApplication.shared.setActivationPolicy(.prohibited)

        try ProductConfig.prepareDirectories()
        try seed(WorklogDatabase())
        let model = AppModel.shared
        model.sessions.screenshotService.setEnabled(false)
        defer { model.shutdown() }

        try render(TodayView(), "hoy", model, CGSize(width: 980, height: 740), output)
        try render(HistoryView(), "historial", model, CGSize(width: 980, height: 620), output)
        try render(ClientsProjectsView(), "proyectos", model, CGSize(width: 980, height: 480), output)
        try render(PrivacyView(), "privacidad", model, CGSize(width: 980, height: 480), output)
        try render(TodayView(), "hoy-oscuro", model, CGSize(width: 980, height: 740), output, dark: true)
    }

    private static func render(
        _ view: some View,
        _ name: String,
        _ model: AppModel,
        _ size: CGSize,
        _ output: URL,
        dark: Bool = false
    ) throws {
        let host = NSHostingView(rootView: view
            .environmentObject(model)
            .environmentObject(model.sessions)
            .environmentObject(model.activityWatch)
            .environmentObject(model.sharing)
            .environment(\.locale, ProductConfig.locale)
            .frame(width: size.width, height: size.height)
            .background(Color(nsColor: .windowBackgroundColor)))
        let window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -4000, y: -4000), size: size),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentView = host
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width * 2),
            pixelsHigh: Int(size.height * 2),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { throw WorklogError.export("No se pudo crear la imagen \(name).") }
        bitmap.size = size
        host.cacheDisplay(in: host.bounds, to: bitmap)
        try bitmap.representation(using: .png, properties: [:])?
            .write(to: output.appendingPathComponent("\(name).png"))
        window.orderOut(nil)
    }

    private static func seed(_ database: WorklogDatabase) throws {
        guard try database.sessions().isEmpty, let client = try database.clients().first else { return }
        let projects = try database.projects(clientID: client.id)
        let tasks = try database.tasks()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        // (días atrás, hora de inicio, minutos, proyecto, tarea, texto)
        let plan: [(Int, Double, Double, String, String, String)] = [
            (0, 0.0, 0, "", "", ""),
            (1, 9.0, 95, "Desarrollo", "Desarrollo", "Pantalla de inicio de la app"),
            (1, 11.2, 70, "Desarrollo", "Corrección de errores", "Arreglar el filtro por fecha"),
            (1, 16.0, 110, "Contenido", "Edición de fotografías", "Fotos de la excursión"),
            (2, 9.5, 130, "MiniApp de Telegram", "MiniApp de Telegram", "Ficha de producto"),
            (2, 17.0, 45, "Administración", "Planificación", "Plan de la semana"),
            (3, 10.0, 160, "Desarrollo", "Desarrollo", "Exportar informes a PDF"),
            (4, 9.2, 80, "Contenido", "Publicación de contenido", "Preparar el boletín"),
            (4, 12.0, 60, "Desarrollo", "Seguridad", "Revisar permisos de la carpeta de datos"),
            (5, 10.5, 90, "Administración", "Reuniones", "Reunión de seguimiento")
        ]
        var entries = plan.filter { $0.2 > 0 }
        // Las sesiones de «hoy» se colocan antes de la hora actual, sea cual sea.
        let elapsedToday = Date().timeIntervalSince(today) / 3600
        let available = max(0.6, elapsedToday - 0.1)
        entries.append((0, available * 0.05, available * 0.30 * 60, "Desarrollo", "Desarrollo", "Gráfica de los últimos siete días"))
        entries.append((0, available * 0.42, available * 0.16 * 60, "Contenido", "Edición de fotografías", "Capturas para el README"))
        entries.append((0, available * 0.66, available * 0.28 * 60, "MiniApp de Telegram", "Corrección de errores", "Botones que no caben en el móvil"))

        for (daysAgo, hour, minutes, projectName, taskName, text) in entries {
            guard let project = projects.first(where: { $0.name == projectName }),
                  let task = tasks.first(where: { $0.name == taskName }),
                  let day = calendar.date(byAdding: .day, value: -daysAgo, to: today)
            else { throw WorklogError.database("Falta \(projectName) o \(taskName) en los datos iniciales.") }
            let start = day.addingTimeInterval(hour * 3600)
            let length = minutes * 60
            try database.save(session: SessionRecord(
                id: UUID(),
                clientID: client.id,
                projectID: project.id,
                taskID: task.id,
                description: text,
                tags: ["ejemplo"],
                startedAt: start,
                endedAt: start.addingTimeInterval(length),
                state: .finished,
                timezone: ProductConfig.timezone.identifier,
                isBillable: project.isBillable,
                hourlyRate: nil,
                activeSeconds: (length * 0.82).rounded(),
                afkSeconds: (length * 0.08).rounded(),
                pausedSeconds: (length * 0.10).rounded(),
                suspendedSeconds: 0,
                screenshotCount: 0,
                initialNote: "",
                expectedResults: "",
                integrityStatus: "sample",
                schemaVersion: ProductConfig.schemaVersion
            ))
        }
    }
}
