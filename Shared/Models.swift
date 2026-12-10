import Foundation

struct Exercise: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var sets = 3
    var reps = 10
    var seconds = 0      // > 0 makes it a timed set (plank, wall sit…) and reps are ignored
    var weight = 0.0     // kg, 0 = bodyweight
    var rest = 90        // seconds between sets
    var catalogID: String?   // built-in exercise it was picked from (see Catalog.swift); nil for custom ones
    var notes: String?       // free text, e.g. machine settings; optional so older saved data still loads
    var circuit: UUID?       // exercises next to each other with the same value are done back to back (see circuit(at:))

    var target: String { seconds > 0 ? "\(sets) × \(clock(seconds))" : "\(sets) × \(reps)" }
    var amount: String { seconds > 0 ? clock(seconds) : "\(reps) reps" }
    var load: String { weight > 0 ? "\(weight.formatted()) kg" : "Bodyweight" }
}

// A circuit: its exercises are done one after the other without rest, then comes the rest,
// and the whole thing is repeated. Its exercises share the number of sets (the rounds) and the rest.
extension Array where Element == Exercise {
    func circuit(at i: Int) -> Range<Int> {
        guard let id = self[i].circuit else { return i..<i + 1 }
        var first = i, last = i
        while first > 0, self[first - 1].circuit == id { first -= 1 }
        while last + 1 < count, self[last + 1].circuit == id { last += 1 }
        return first..<last + 1
    }

    // Moving, deleting or taking an exercise out of a circuit can leave a circuit with a single
    // exercise, or split it into two parts with the same id, whose rounds and rest would then keep
    // changing together. A lone exercise becomes a normal one; a second part gets its own id.
    func tidiedCircuits() -> [Exercise] {
        var result = self, seen: Set<UUID> = []
        var i = 0
        while i < result.count {
            let run = result.circuit(at: i)
            if let id = result[i].circuit {
                if run.count == 1 {
                    result[i].circuit = nil
                } else if seen.contains(id) {
                    let new = UUID()
                    for j in run { result[j].circuit = new }
                }
                seen.insert(id)
            }
            i = run.upperBound
        }
        return result
    }
}

struct Routine: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var weekdays: [Int] = []   // Calendar weekdays, 1 = Sunday
    var exercises: [Exercise] = []

    var title: String { name.isEmpty ? "New routine" : name }
    var isEmpty: Bool { name.isEmpty && weekdays.isEmpty && exercises.isEmpty }

    // Rough length of the session: about 40 s of work per set, plus the rests.
    var minutes: Int {
        exercises.indices.reduce(0) { total, i in
            let exercise = exercises[i], rests = i == exercises.circuit(at: i).upperBound - 1
            return total + exercise.sets * (max(exercise.seconds, 40) + (rests ? exercise.rest : 0))
        } / 60
    }
    var isToday: Bool { weekdays.contains(Calendar.current.component(.weekday, from: .now)) }
    var days: String {
        mondayFirst.filter { weekdays.contains($0) }.map { Calendar.current.shortWeekdaySymbols[$0 - 1] }.joined(separator: " · ")
    }
}

// One completed exercise: what was lifted, and the weight chosen for next time.
struct LogEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var exerciseID: UUID
    var name: String
    var weight: Double
    var target: String
    var next: Double
}

struct GymData: Codable {
    var routines: [Routine] = []
    var log: [LogEntry] = []
}

let mondayFirst = [2, 3, 4, 5, 6, 7, 1]

func clock(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }
