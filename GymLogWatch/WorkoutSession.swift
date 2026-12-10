import HealthKit

// A HealthKit workout session keeps the app running (and in front on wrist raise) for the
// whole workout, so the rest timer still buzzes with the wrist down. It also saves the
// workout to Health. If it cannot start, the app works the same but only buzzes while on screen.
// One for the whole app, owned by the navigation (see GymLogWatchApp), so presenting a sheet
// during the workout cannot end it. On the main actor, so start() and stop() never overlap.
@MainActor
final class WorkoutSession {
    static let shared = WorkoutSession()
    private let health = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var running = false   // from start() to stop(), also while start() waits for the permission

    private init() {}

    func start() async {
        guard HKHealthStore.isHealthDataAvailable(), !running else { return }
        running = true
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        do {
            // The builder only saves the samples it may write: without these the workout lands in
            // Fitness with no calories or heart rate.
            let samples: Set<HKSampleType> = [HKQuantityType(.activeEnergyBurned), HKQuantityType(.basalEnergyBurned), HKQuantityType(.heartRate)]
            try await health.requestAuthorization(toShare: samples.union([HKObjectType.workoutType()]), read: samples)
            // The workout may have been finished while the permission sheet was up.
            guard running else { return }
            let session = try HKWorkoutSession(healthStore: health, configuration: configuration)
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: health, workoutConfiguration: configuration)
            self.session = session
            self.builder = builder
            session.startActivity(with: .now)
            try await builder.beginCollection(at: .now)
        } catch {
            print("Workout session unavailable:", error)
        }
    }

    func stop() async {
        running = false
        guard let session, let builder else { return }
        self.session = nil
        self.builder = nil
        session.end()
        do {
            try await builder.endCollection(at: .now)
            try await builder.finishWorkout()
        } catch {
            print("Workout not saved:", error)
        }
    }
}
