import SwiftUI

@main
struct GymLogWatchApp: App {
    @State private var store = Store()
    @State private var path: [Routine] = []
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $path) {
                // Today's routines first.
                List(store.data.routines.filter(\.isToday) + store.data.routines.filter { !$0.isToday }) { routine in
                    // Value-based, so the workout screen is only built when a routine is opened.
                    NavigationLink(value: routine) {
                        VStack(alignment: .leading) {
                            Text(routine.title).font(.headline)
                            Text(routine.isToday ? "Today · \(routine.exercises.count) exercises" : "\(routine.exercises.count) exercises")
                                .font(.footnote)
                                .foregroundStyle(routine.isToday ? Color.green : Color.secondary)
                        }
                    }
                    .disabled(routine.exercises.isEmpty)
                }
                .overlay {
                    if store.data.routines.isEmpty {
                        Text("Create a routine on your iPhone").multilineTextAlignment(.center).foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("GymLog")
                .navigationDestination(for: Routine.self) { WorkoutView(routine: $0) }
            }
            .environment(store)
            // Leaving the workout screen, however it happens, ends the workout session.
            .onChange(of: path) {
                if path.isEmpty { Task { await WorkoutSession.shared.stop() } }
            }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active { store.refresh() }
        }
    }
}
