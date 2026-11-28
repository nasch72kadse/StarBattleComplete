import Foundation

enum CellMark: String, Codable {
    case empty
    case star
    case excluded
}

struct CellChange: Codable, Equatable {
    let cell: Int
    let mark: CellMark
}

struct Puzzle: Identifiable {
    enum UnitKind: CaseIterable {
        case row
        case column
        case region

        var noun: String {
            switch self {
            case .row: "Zeile"
            case .column: "Spalte"
            case .region: "Gebiet"
            }
        }
    }

    struct Unit {
        let kind: UnitKind
        let index: Int
        let cells: [Int]

        var name: String {
            let number = kind == .row ? Puzzle.rowLabel(index) : String(index + 1)
            return "\(kind.noun) \(number)"
        }
    }

    static let starsPerUnit = 2

    let id: String
    let title: String
    let size: Int
    let regions: [Int]
    let solution: Set<Int>
    let units: [Unit]
    let neighbors: [Set<Int>]
    let regionColors: [Int]

    var cellCount: Int { size * size }
    var starGoal: Int { size * Self.starsPerUnit }

    init(id: String, title: String, map: [String], solution: [Int]) {
        let size = map.count
        let regions = map.flatMap { $0.compactMap(\.wholeNumberValue) }

        self.id = id
        self.title = title
        self.size = size
        self.regions = regions
        self.solution = Set(solution)
        self.units = UnitKind.allCases.flatMap { kind in
            (0..<size).map { index in
                let cells: [Int]
                switch kind {
                case .row:
                    cells = (0..<size).map { index * size + $0 }
                case .column:
                    cells = (0..<size).map { $0 * size + index }
                case .region:
                    cells = regions.indices.filter { regions[$0] == index }
                }
                return Unit(kind: kind, index: index, cells: cells)
            }
        }
        self.neighbors = regions.indices.map { cell in
            let row = cell / size
            let column = cell % size
            var adjacent = Set<Int>()
            for y in max(0, row - 1)...min(size - 1, row + 1) {
                for x in max(0, column - 1)...min(size - 1, column + 1) {
                    let other = y * size + x
                    if other != cell { adjacent.insert(other) }
                }
            }
            return adjacent
        }

        var bordering = Array(repeating: Set<Int>(), count: size)
        for cell in regions.indices {
            let region = regions[cell]
            for other in [
                cell % size < size - 1 ? cell + 1 : nil,
                cell / size < size - 1 ? cell + size : nil
            ].compactMap({ $0 }) where region != regions[other] {
                bordering[region].insert(regions[other])
                bordering[regions[other]].insert(region)
            }
        }

        var colors = Array(repeating: -1, count: size)
        for region in bordering.indices {
            let taken = bordering[region].map { colors[$0] }
            colors[region] = (0..<size).first { !taken.contains($0) } ?? 0
        }
        self.regionColors = colors
    }

    static func rowLabel(_ row: Int) -> String {
        String(UnicodeScalar(65 + row)!)
    }

    func coordinate(_ cell: Int) -> String {
        "\(Self.rowLabel(cell / size))\(cell % size + 1)"
    }

    func starCells(in marks: [CellMark]) -> Set<Int> {
        Set(marks.indices.filter { marks[$0] == .star })
    }

    func conflicts(among stars: Set<Int>) -> Set<Int> {
        var conflicts = Set(stars.filter { !neighbors[$0].isDisjoint(with: stars) })
        for unit in units {
            let members = stars.intersection(unit.cells)
            if members.count > Self.starsPerUnit {
                conflicts.formUnion(members)
            }
        }
        return conflicts
    }

    func isSolved(_ stars: Set<Int>) -> Bool {
        stars.count == starGoal && conflicts(among: stars).isEmpty
    }
}
