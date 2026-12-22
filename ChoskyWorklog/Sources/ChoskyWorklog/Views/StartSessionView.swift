import SwiftUI

struct StartSessionView: View {
    @EnvironmentObject private var sessions: SessionManager
    @Binding var isPresented: Bool
    @State private var clientID: UUID?
    @State private var projectID: UUID?
    @State private var taskID: UUID?
    @State private var description = ""
    @State private var tags = ""
    @State private var billable = true
    @State private var screenshotsEnabled = true
    @State private var initialNote = ""
    @State private var expectedResults = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Iniciar trabajo").font(.largeTitle.bold())
            Form {
                Picker("Cliente", selection: $clientID) {
                    Text("Seleccionar").tag(nil as UUID?)
                    ForEach(sessions.clients) { Text($0.name).tag($0.id as UUID?) }
                }
                Picker("Proyecto", selection: $projectID) {
                    Text("Seleccionar").tag(nil as UUID?)
                    ForEach(sessions.projects(for: clientID)) {
                        Text($0.name).tag($0.id as UUID?)
                    }
                }
                Picker("Tarea", selection: $taskID) {
                    Text("Seleccionar").tag(nil as UUID?)
                    ForEach(sessions.tasks(for: projectID)) {
                        Text($0.name).tag($0.id as UUID?)
                    }
                }
                TextField("Descripción", text: $description, axis: .vertical)
                TextField("Etiquetas separadas por comas", text: $tags)
                Toggle("Trabajo facturable", isOn: $billable)
                Toggle("Capturas aleatorias activadas", isOn: $screenshotsEnabled)
                TextField("Nota inicial", text: $initialNote, axis: .vertical)
                TextField("Resultados esperados", text: $expectedResults, axis: .vertical)
            }
            HStack {
                Spacer()
                Button("Cancelar") { isPresented = false }
                Button("Iniciar trabajo") {
                    guard let clientID, let projectID, let taskID else { return }
                    sessions.start(SessionDraft(
                        clientID: clientID,
                        projectID: projectID,
                        taskID: taskID,
                        description: description,
                        tags: tags.split(separator: ",").map {
                            $0.trimmingCharacters(in: .whitespaces)
                        },
                        isBillable: billable,
                        hourlyRate: sessions.projects.first(where: { $0.id == projectID })?.hourlyRate,
                        screenshotsEnabled: screenshotsEnabled,
                        initialNote: initialNote,
                        expectedResults: expectedResults
                    ))
                    if sessions.activeSession != nil { isPresented = false }
                }
                .buttonStyle(.borderedProminent)
                .disabled(clientID == nil || projectID == nil || taskID == nil)
            }
        }
        .padding(28)
        .frame(width: 620)
        .onAppear {
            clientID = sessions.clients.first?.id
            projectID = sessions.projects(for: clientID).first?.id
            taskID = sessions.tasks(for: projectID).first?.id
        }
        .onChange(of: clientID) {
            projectID = sessions.projects(for: clientID).first?.id
        }
        .onChange(of: projectID) {
            taskID = sessions.tasks(for: projectID).first?.id
            if let projectID,
               let project = sessions.projects.first(where: { $0.id == projectID }) {
                billable = project.isBillable
            }
        }
    }
}
