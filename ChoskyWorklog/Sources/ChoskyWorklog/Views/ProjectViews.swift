import SwiftUI

struct ClientsProjectsView: View {
    @EnvironmentObject private var sessions: SessionManager
    @State private var newClient = ""
    @State private var newProject = ""
    @State private var selectedClient: UUID?

    var body: some View {
        HSplitView {
            VStack(alignment: .leading) {
                Text("Clientes").font(.title2.bold())
                List(sessions.clients, selection: $selectedClient) { client in
                    Label(client.name, systemImage: "person.crop.circle")
                        .tag(client.id)
                }
                HStack {
                    TextField("Nuevo cliente", text: $newClient)
                    Button("Añadir") {
                        sessions.createClient(name: newClient)
                        newClient = ""
                    }
                    .disabled(newClient.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding()
            .frame(minWidth: 320)
            VStack(alignment: .leading) {
                Text("Proyectos").font(.title2.bold())
                List(sessions.projects(for: selectedClient)) { project in
                    HStack {
                        Circle().fill(Color(hex: project.color)).frame(width: 10, height: 10)
                        Text(project.name)
                        Spacer()
                        if project.isBillable { Image(systemName: "eurosign.circle") }
                    }
                }
                HStack {
                    TextField("Nuevo proyecto", text: $newProject)
                    Button("Añadir") {
                        guard let selectedClient else { return }
                        sessions.createProject(clientID: selectedClient, name: newProject)
                        newProject = ""
                    }
                    .disabled(selectedClient == nil || newProject.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding()
            .frame(minWidth: 420)
        }
        .onAppear { selectedClient = sessions.clients.first?.id }
    }
}
