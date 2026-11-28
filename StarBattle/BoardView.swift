import SwiftUI

enum Theme {
    static let background = Color(red: 0.043, green: 0.060, blue: 0.100)
    static let panel = Color(red: 0.078, green: 0.102, blue: 0.153)
    static let border = Color(red: 0.168, green: 0.199, blue: 0.266)
    static let primary = Color(red: 0.955, green: 0.949, blue: 0.921)
    static let secondary = Color(red: 0.640, green: 0.691, blue: 0.775)
    static let gold = Color(red: 0.984, green: 0.773, blue: 0.376)
    static let green = Color(red: 0.576, green: 0.871, blue: 0.741)
    static let red = Color(red: 1.0, green: 0.56, blue: 0.56)

    static let regions: [Color] = [
        Color(red: 0.112, green: 0.205, blue: 0.315),
        Color(red: 0.266, green: 0.166, blue: 0.316),
        Color(red: 0.102, green: 0.256, blue: 0.252),
        Color(red: 0.295, green: 0.216, blue: 0.166),
        Color(red: 0.180, green: 0.203, blue: 0.347),
        Color(red: 0.302, green: 0.174, blue: 0.244),
        Color(red: 0.185, green: 0.265, blue: 0.184),
        Color(red: 0.188, green: 0.226, blue: 0.284),
        Color(red: 0.303, green: 0.254, blue: 0.152),
        Color(red: 0.183, green: 0.199, blue: 0.282)
    ]
}

struct BoardView: View {
    let puzzle: Puzzle
    let marks: [CellMark]
    let hint: Hint?
    let onTap: (Int) -> Void

    private let ruler: CGFloat = 24

    var body: some View {
        GeometryReader { geometry in
            let edge = geometry.size.width - ruler
            let tile = edge / CGFloat(puzzle.size)
            let stars = puzzle.starCells(in: marks)
            let conflicts = puzzle.conflicts(among: stars)
            let isSolved = puzzle.isSolved(stars)
            let targets = hint?.targets ?? []
            let context = hint?.context ?? []
            let regions = puzzle.units.filter { $0.kind == .region }
            let regionLabels = Set(regions.compactMap(\.cells.first))

            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Image(systemName: "plus")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(Theme.secondary.opacity(0.65))
                        .frame(width: ruler, height: ruler)
                    ForEach(0..<puzzle.size, id: \.self) { column in
                        let count = stars.intersection(puzzle.units[puzzle.size + column].cells).count
                        rulerLabel(String(column + 1), count: count)
                            .frame(width: tile, height: ruler)
                    }
                }
                .accessibilityHidden(true)

                HStack(spacing: 0) {
                    VStack(spacing: 0) {
                        ForEach(0..<puzzle.size, id: \.self) { row in
                            let count = stars.intersection(puzzle.units[row].cells).count
                            rulerLabel(Puzzle.rowLabel(row), count: count)
                                .frame(width: ruler, height: tile)
                        }
                    }
                    .accessibilityHidden(true)

                    VStack(spacing: 0) {
                        ForEach(0..<puzzle.size, id: \.self) { row in
                            HStack(spacing: 0) {
                                ForEach(0..<puzzle.size, id: \.self) { column in
                                    let index = row * puzzle.size + column
                                    let region = puzzle.regions[index]
                                    let mark = marks[index]
                                    let isTarget = targets.contains(index)
                                    let isConflict = conflicts.contains(index)

                                    Button { onTap(index) } label: {
                                        BoardCell(
                                            mark: mark,
                                            color: Theme.regions[puzzle.regionColors[region]],
                                            regionLabel: regionLabels.contains(index) ? String(region + 1) : nil,
                                            isTarget: isTarget,
                                            isContext: context.contains(index),
                                            isConflict: isConflict,
                                            side: tile
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("\(puzzle.coordinate(index)), Gebiet \(region + 1)")
                                    .accessibilityValue(cellDescription(mark, isTarget: isTarget, isConflict: isConflict))
                                    .accessibilityIdentifier("cell-\(puzzle.coordinate(index))")
                                    .disabled(isSolved)
                                }
                            }
                        }
                    }
                    .overlay { boundaries.allowsHitTesting(false) }
                    .clipShape(.rect(cornerRadius: 8))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(Theme.secondary.opacity(0.72), lineWidth: 1.35)
                            .allowsHitTesting(false)
                    }
                    .sensoryFeedback(.selection, trigger: marks)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Spielfeld")
    }

    private func rulerLabel(_ label: String, count: Int) -> some View {
        Text(label)
            .font(.system(size: 11, weight: count == 2 ? .bold : .medium, design: .monospaced))
            .foregroundStyle(count > 2 ? Theme.red : count == 2 ? Theme.gold : Theme.secondary)
    }

    private var boundaries: some View {
        Canvas { context, size in
            let length = size.width / CGFloat(puzzle.size)
            var grid = Path()
            var borders = Path()

            for row in 0..<puzzle.size {
                for column in 0..<puzzle.size {
                    let index = row * puzzle.size + column
                    let x = CGFloat(column) * length
                    let y = CGFloat(row) * length

                    if column > 0 {
                        let separatesRegions = puzzle.regions[index] != puzzle.regions[index - 1]
                        let start = CGPoint(x: x, y: y)
                        let end = CGPoint(x: x, y: y + length)
                        if separatesRegions {
                            borders.move(to: start)
                            borders.addLine(to: end)
                        } else {
                            grid.move(to: start)
                            grid.addLine(to: end)
                        }
                    }

                    if row > 0 {
                        let separatesRegions = puzzle.regions[index] != puzzle.regions[index - puzzle.size]
                        let start = CGPoint(x: x, y: y)
                        let end = CGPoint(x: x + length, y: y)
                        if separatesRegions {
                            borders.move(to: start)
                            borders.addLine(to: end)
                        } else {
                            grid.move(to: start)
                            grid.addLine(to: end)
                        }
                    }
                }
            }

            context.stroke(grid, with: .color(.white.opacity(0.16)), lineWidth: 0.6)
            context.stroke(
                borders,
                with: .color(Theme.primary.opacity(0.68)),
                style: StrokeStyle(lineWidth: 1.65, lineCap: .square)
            )
        }
        .accessibilityHidden(true)
    }

    private func cellDescription(_ mark: CellMark, isTarget: Bool, isConflict: Bool) -> String {
        var text: String
        switch mark {
        case .empty: text = "Leer"
        case .star: text = "Stern"
        case .excluded: text = "Ausgeschlossen"
        }
        if isConflict { text += ", Regelkonflikt" }
        if isTarget { text += ", vom Hinweis markiert" }
        return text
    }
}

private struct BoardCell: View {
    let mark: CellMark
    let color: Color
    let regionLabel: String?
    let isTarget: Bool
    let isContext: Bool
    let isConflict: Bool
    let side: CGFloat

    var body: some View {
        ZStack {
            color
            if isTarget {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.gold.opacity(0.27))
                    .strokeBorder(Theme.gold, lineWidth: 1.65)
                    .padding(2.5)
            } else if isContext {
                Theme.gold.opacity(0.09)
            }

            if let regionLabel {
                Text(regionLabel)
                    .font(.system(size: max(7, side * 0.22), weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.primary.opacity(0.55))
                    .padding(.top, 2.5)
                    .padding(.leading, 3.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }

            switch mark {
            case .empty:
                if isTarget {
                    Circle()
                        .strokeBorder(Theme.gold.opacity(0.9), lineWidth: 1.1)
                        .frame(width: side * 0.20, height: side * 0.20)
                }
            case .star:
                Image(systemName: "star.fill")
                    .font(.system(size: side * 0.54, weight: .semibold))
                    .foregroundStyle(isConflict ? Theme.red : Theme.gold)
                    .shadow(color: (isConflict ? Theme.red : Theme.gold).opacity(0.32), radius: 4)
            case .excluded:
                Image(systemName: "xmark")
                    .font(.system(size: side * 0.29, weight: .medium))
                    .foregroundStyle(Theme.secondary)
            }
        }
        .frame(width: side, height: side)
        .contentShape(Rectangle())
    }
}
