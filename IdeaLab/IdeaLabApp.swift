import SwiftUI
import SwiftData

@main
struct IdeaLabApp: App {
    var body: some Scene {
        WindowGroup { WorkspaceView() }
            .modelContainer(for: [LabEntry.self, Assessment.self])
    }
}
