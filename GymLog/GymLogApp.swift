import SwiftUI

@main
struct GymLogApp: App {
    @State private var store = Store()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TabView {
                RoutinesView().tabItem { Label("Routines", systemImage: "dumbbell") }
                HistoryView().tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }
            }
            .environment(store)
            .onChange(of: store.data.routines) { store.routinesChanged() }
        }
        // A save still waiting for the typing to pause is written before the app is suspended.
        .onChange(of: scenePhase) {
            if scenePhase != .active { store.save() }
        }
    }
}
