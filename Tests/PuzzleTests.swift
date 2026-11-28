import XCTest
@testable import StarBattle

final class PuzzleTests: XCTestCase {
    func testEveryPuzzleHasOneSolutionAndConnectedRegions() {
        for puzzle in Puzzle.library {
            XCTAssertEqual(puzzle.regions.count, puzzle.cellCount, puzzle.title)
            XCTAssertEqual(Set(puzzle.regions).count, puzzle.size, puzzle.title)
            XCTAssertTrue(puzzle.isSolved(puzzle.solution), puzzle.title)
            XCTAssertEqual(enumeratedSolutions(for: puzzle), [puzzle.solution], puzzle.title)

            for region in puzzle.units where region.kind == .region {
                let members = Set(region.cells)
                var reached: Set<Int> = [region.cells[0]]
                var frontier = Array(reached)
                while let cell = frontier.popLast() {
                    let row = cell / puzzle.size
                    let column = cell % puzzle.size
                    for neighbor in puzzle.neighbors[cell] where members.contains(neighbor) {
                        let distance = abs(row - neighbor / puzzle.size) + abs(column - neighbor % puzzle.size)
                        if distance == 1 && reached.insert(neighbor).inserted {
                            frontier.append(neighbor)
                        }
                    }
                }
                XCTAssertEqual(reached, members, "\(puzzle.title), \(region.name)")
            }
        }
    }

    func testDiagonalContactAndOverfilledGroupsAreConflicts() {
        let puzzle = Puzzle.library[0]
        XCTAssertEqual(puzzle.conflicts(among: [0, puzzle.size + 1]), [0, puzzle.size + 1])
        XCTAssertEqual(puzzle.conflicts(among: [0, 3, 6]), [0, 3, 6])
        XCTAssertEqual(puzzle.conflicts(among: [0, 3 * puzzle.size, 6 * puzzle.size]), [0, 3 * puzzle.size, 6 * puzzle.size])
        XCTAssertEqual(puzzle.conflicts(among: [2, 5, 2 * puzzle.size + 4]), [2, 5, 2 * puzzle.size + 4])
    }

    func testHintsSolveEveryPuzzleAndRepairWrongMarks() throws {
        for puzzle in Puzzle.library {
            let empty = Array(repeating: CellMark.empty, count: puzzle.cellCount)
            var marks = empty
            for index in marks.indices where index.isMultiple(of: 3) {
                marks[index] = puzzle.solution.contains(index) ? .excluded : .star
            }

            for initial in [empty, marks] {
                var marks = initial
                for _ in 0..<(puzzle.cellCount * 2) {
                    if puzzle.isSolved(puzzle.starCells(in: marks)) { break }
                    let hint = try XCTUnwrap(puzzle.hint(for: marks), puzzle.title)
                    XCTAssertFalse(hint.changes.isEmpty, puzzle.title)
                    for change in hint.changes {
                        XCTAssertNotEqual(marks[change.cell], change.mark, puzzle.title)
                        if change.mark != .empty {
                            XCTAssertEqual(change.mark == .star, puzzle.solution.contains(change.cell), puzzle.title)
                        }
                        marks[change.cell] = change.mark
                    }
                }

                XCTAssertEqual(puzzle.starCells(in: marks), puzzle.solution, puzzle.title)
                XCTAssertNil(puzzle.hint(for: marks), puzzle.title)
            }
        }
    }

    func testHintPreviewApplyUndoAndPersistence() throws {
        let suite = "starBattle.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let game = GameSession(defaults: defaults)
        let first = game.puzzle
        let initial = game.marks
        game.showHint()
        let hint = try XCTUnwrap(game.currentHint)
        XCTAssertEqual(game.marks, initial)

        game.applyHint()
        XCTAssertNil(game.currentHint)
        for change in hint.changes {
            XCTAssertEqual(game.marks[change.cell], change.mark)
        }
        let changed = game.marks

        game.select(game.puzzles[1])
        XCTAssertTrue(game.marks.allSatisfy { $0 == .empty })
        let restored = GameSession(defaults: defaults)
        XCTAssertEqual(restored.puzzle.id, game.puzzle.id)
        restored.select(first)
        XCTAssertEqual(restored.marks, changed)
        restored.undo()
        XCTAssertEqual(restored.marks, initial)
    }

    // Count independently of the hint engine, stopping as soon as a second solution is found.
    private func enumeratedSolutions(for puzzle: Puzzle) -> [Set<Int>] {
        let size = puzzle.size
        var solutions: [Set<Int>] = []
        var columns = Array(repeating: 0, count: size)
        var regions = columns
        var selected: [Int] = []
        let pairs: [(Int, Int)] = (0..<size).flatMap { left in
            (0..<size).filter { $0 >= left + 2 }.map { (left, $0) }
        }

        func visit(row: Int, previous: (Int, Int)?) {
            if row == size {
                solutions.append(Set(selected))
                return
            }

            for (left, right) in pairs {
                if solutions.count == 2 { return }
                guard columns[left] < 2 && columns[right] < 2 else { continue }
                if let (priorLeft, priorRight) = previous,
                   [abs(left - priorLeft), abs(left - priorRight), abs(right - priorLeft), abs(right - priorRight)]
                    .contains(where: { $0 <= 1 }) {
                    continue
                }

                let first = row * size + left
                let second = row * size + right
                let firstRegion = puzzle.regions[first]
                let secondRegion = puzzle.regions[second]
                guard regions[firstRegion] < 2 && regions[secondRegion] < 2 else { continue }
                guard firstRegion != secondRegion || regions[firstRegion] == 0 else { continue }

                columns[left] += 1
                columns[right] += 1
                regions[firstRegion] += 1
                regions[secondRegion] += 1
                selected.append(contentsOf: [first, second])
                let remainingRows = size - row - 1
                let canFillColumns = columns.indices.allSatisfy { column in
                    let possible = column == left || column == right ? remainingRows / 2 : (remainingRows + 1) / 2
                    return columns[column] + possible >= 2
                }
                if canFillColumns { visit(row: row + 1, previous: (left, right)) }
                selected.removeLast(2)
                regions[secondRegion] -= 1
                regions[firstRegion] -= 1
                columns[right] -= 1
                columns[left] -= 1
            }
        }

        visit(row: 0, previous: nil)
        return solutions
    }
}
