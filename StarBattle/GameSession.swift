import Foundation
import Observation

@Observable
final class GameSession {
    private struct Progress: Codable {
        var marks: [CellMark]
        var history: [[CellChange]] = []
    }

    private struct SavedGame: Codable {
        var selectedID: String
        var progress: [String: Progress] = [:]
    }

    private static let storageKey = "starBattle.savedGame.v1"

    let puzzles: [Puzzle]
    private let defaults: UserDefaults
    private var saved: SavedGame

    var inputMode = CellMark.star
    var currentHint: Hint?

    init(puzzles: [Puzzle] = Puzzle.library, defaults: UserDefaults = .standard) {
        self.puzzles = puzzles
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
           let restored = try? JSONDecoder().decode(SavedGame.self, from: data),
           puzzles.contains(where: { $0.id == restored.selectedID }) {
            self.saved = restored
        } else {
            self.saved = SavedGame(selectedID: puzzles[0].id)
        }
    }

    var puzzle: Puzzle { puzzles.first { $0.id == saved.selectedID } ?? puzzles[0] }
    var marks: [CellMark] { progress(for: puzzle).marks }
    var stars: Set<Int> { puzzle.starCells(in: marks) }
    var canUndo: Bool { !progress(for: puzzle).history.isEmpty }
    var isSolved: Bool { puzzle.isSolved(stars) }

    func status(for puzzle: Puzzle) -> (starCount: Int, isSolved: Bool) {
        let stars = puzzle.starCells(in: progress(for: puzzle).marks)
        return (stars.count, puzzle.isSolved(stars))
    }

    func select(_ puzzle: Puzzle) {
        saved.selectedID = puzzle.id
        currentHint = nil
        inputMode = .star
        save()
    }

    func tap(_ cell: Int) {
        guard !isSolved else { return }
        let newMark: CellMark = marks[cell] == inputMode ? .empty : inputMode
        apply([CellChange(cell: cell, mark: newMark)])
    }

    func showHint() {
        currentHint = puzzle.hint(for: marks)
    }

    func applyHint() {
        guard let currentHint else { return }
        apply(currentHint.changes)
    }

    func undo() {
        var progress = progress(for: puzzle)
        guard let previous = progress.history.popLast() else { return }
        for change in previous {
            progress.marks[change.cell] = change.mark
        }
        saved.progress[puzzle.id] = progress
        currentHint = nil
        save()
    }

    func reset() {
        saved.progress.removeValue(forKey: puzzle.id)
        currentHint = nil
        inputMode = .star
        save()
    }

    private func apply(_ changes: [CellChange]) {
        var progress = progress(for: puzzle)
        let previous = changes.map { CellChange(cell: $0.cell, mark: progress.marks[$0.cell]) }
        for change in changes {
            progress.marks[change.cell] = change.mark
        }
        progress.history.append(previous)
        saved.progress[puzzle.id] = progress
        currentHint = nil
        save()
    }

    private func progress(for puzzle: Puzzle) -> Progress {
        if let progress = saved.progress[puzzle.id], progress.marks.count == puzzle.cellCount {
            return progress
        }
        return Progress(marks: Array(repeating: .empty, count: puzzle.cellCount))
    }

    private func save() {
        if let data = try? JSONEncoder().encode(saved) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }
}
