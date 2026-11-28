import Foundation

struct Hint {
    let title: String
    let explanation: String
    let changes: [CellChange]
    let context: Set<Int>

    var targets: Set<Int> { Set(changes.map(\.cell)) }

    var actionTitle: String {
        switch changes[0].mark {
        case .empty: "Markierung entfernen"
        case .star: changes.count == 1 ? "Stern setzen" : "Sterne setzen"
        case .excluded: changes.count == 1 ? "Feld ausschließen" : "Felder ausschließen"
        }
    }
}

extension Puzzle {
    func hint(for marks: [CellMark]) -> Hint? {
        let stars = starCells(in: marks)
        guard !isSolved(stars) else { return nil }

        if let correction = correctionHint(marks: marks, stars: stars) {
            return correction
        }

        let fullUnits = units.filter { stars.intersection($0.cells).count == Self.starsPerUnit }
        var unavailable = Set(fullUnits.flatMap(\.cells))
        for star in stars {
            unavailable.formUnion(neighbors[star])
        }
        let available = Set(marks.indices.filter { marks[$0] == .empty && !unavailable.contains($0) })

        var partnerHint: Hint?
        for unit in units {
            let missing = Self.starsPerUnit - stars.intersection(unit.cells).count
            guard missing > 0 else { continue }
            let candidates = unit.cells.filter { available.contains($0) }
            let placements = placements(for: candidates, count: missing)
            guard let first = placements.first else { continue }

            let forced = placements.dropFirst().reduce(Set(first)) { $0.intersection($1) }
            if let cell = forced.min() {
                let explanation: String
                if candidates.count == missing {
                    explanation = missing == 1
                        ? "In \(unit.name) fehlt noch ein Stern. Nur \(coordinate(cell)) kommt dafür infrage."
                        : "In \(unit.name) fehlen noch zwei Sterne. Nur die beiden hervorgehobenen Felder kommen dafür infrage."
                } else if forced.count == 1 {
                    explanation = "In \(unit.name) fehlen zwei Sterne. Jedes mögliche Paar mit genug Abstand enthält \(coordinate(cell))."
                } else {
                    explanation = "In \(unit.name) fehlen zwei Sterne. Nur im markierten Paar halten die Sterne genug Abstand."
                }
                return makeHint(
                    forced.count == 1 ? "Hier gehört ein Stern hin" : "Hier gehören zwei Sterne hin",
                    explanation, forced, .star, Set(unit.cells)
                )
            }

            if partnerHint == nil {
                partnerHint = exclusionHint(unit: unit, candidates: candidates, placements: placements, available: available)
            }
        }
        if let partnerHint { return partnerHint }

        if let confinement = confinementHint(stars: stars, available: available) {
            return confinement
        }

        let emptyCells = Set(marks.indices.filter { marks[$0] == .empty })
        if let star = stars.sorted().max(by: {
            neighbors[$0].intersection(emptyCells).count < neighbors[$1].intersection(emptyCells).count
        }) {
            let blocked = neighbors[star].intersection(emptyCells)
            if !blocked.isEmpty {
                return makeHint(
                    "Halte Abstand zum Stern",
                    "Die hervorgehobenen Felder berühren den Stern in \(coordinate(star)). Dort dürfen keine weiteren Sterne stehen.",
                    blocked, .excluded, [star]
                )
            }
        }
        if let unit = fullUnits.first(where: { !emptyCells.isDisjoint(with: $0.cells) }) {
            return makeHint(
                "Diese Gruppe ist vollständig",
                "\(unit.name) enthält schon zwei Sterne. Alle übrigen Felder dieser Gruppe bleiben sternfrei.",
                emptyCells.intersection(unit.cells), .excluded, Set(unit.cells)
            )
        }

        if let combined = combinedHint(stars: stars, available: available) {
            return combined
        }

        // The local rules gave no move. Reveal one cell of the verified unique solution.
        guard let cell = solution.subtracting(stars).min() else { return nil }
        return makeHint(
            "Ein Stern aus der Lösung",
            "Der Lösungsabgleich für das ganze Gitter zeigt, dass in \(coordinate(cell)) sicher ein Stern steht.",
            [cell], .star, []
        )
    }

    private func correctionHint(marks: [CellMark], stars: Set<Int>) -> Hint? {
        let wrongStars = stars.subtracting(solution)
        if let cell = wrongStars.intersection(conflicts(among: stars)).min() ?? wrongStars.min() {
            let touching = neighbors[cell].intersection(stars)
            let crowded = units.first {
                $0.cells.contains(cell) && stars.intersection($0.cells).count > Self.starsPerUnit
            }
            let explanation: String
            let context: Set<Int>
            if let neighbor = touching.min() {
                explanation = "Die Sterne in \(coordinate(cell)) und \(coordinate(neighbor)) berühren sich. Laut Lösungsabgleich muss der Stern in \(coordinate(cell)) weg."
                context = [neighbor]
            } else if let crowded {
                explanation = "\(crowded.name) enthält mehr als zwei Sterne. Laut Lösungsabgleich muss der Stern in \(coordinate(cell)) weg."
                context = Set(crowded.cells)
            } else {
                explanation = "Mit dem Stern in \(coordinate(cell)) lassen sich die Regeln im gesamten Gitter nicht mehr erfüllen. Entferne ihn, um weiterzulösen."
                context = []
            }
            return makeHint("Entferne einen Stern", explanation, [cell], .empty, context)
        }

        if let cell = solution.sorted().first(where: { marks[$0] == .excluded }) {
            return makeHint(
                "Prüfe eine Markierung",
                "Mit \(coordinate(cell)) als ausgeschlossenem Feld hat das Rätsel keine Lösung. Nimm die Markierung zurück.",
                [cell], .empty, []
            )
        }
        return nil
    }

    private func placements(for candidates: [Int], count: Int) -> [[Int]] {
        if count == 1 { return candidates.map { [$0] } }

        var placements: [[Int]] = []
        for (index, first) in candidates.enumerated() {
            for second in candidates.dropFirst(index + 1) where !neighbors[first].contains(second) {
                placements.append([first, second])
            }
        }
        return placements
    }

    private func exclusionHint(
        unit: Unit, candidates: [Int], placements: [[Int]], available: Set<Int>
    ) -> Hint? {
        let possibleCells = Set(placements.flatMap { $0 })
        let withoutPartner = Set(candidates).subtracting(possibleCells)
        if !withoutPartner.isEmpty {
            return makeHint(
                "Schließe Felder ohne Partner aus",
                "In \(unit.name) fehlen zwei Sterne. Von den hervorgehobenen Feldern aus würde sich der zweite Stern mit dem ersten berühren.",
                withoutPartner, .excluded, Set(unit.cells)
            )
        }
        guard let first = placements.first else { return nil }

        func blocked(by placement: [Int]) -> Set<Int> {
            placement.reduce(into: Set<Int>()) { $0.formUnion(neighbors[$1]) }
        }
        let common = placements.dropFirst().reduce(blocked(by: first)) {
            $0.intersection(blocked(by: $1))
        }.intersection(available).subtracting(unit.cells)

        guard !common.isEmpty else { return nil }
        return makeHint(
            "Schließe Nachbarfelder aus",
            "Jede mögliche Sternplatzierung in \(unit.name) berührt die hervorgehobenen Felder. Dort dürfen keine Sterne stehen.",
            common, .excluded, Set(unit.cells)
        )
    }

    private func confinementHint(stars: Set<Int>, available: Set<Int>) -> Hint? {
        for source in units {
            let missing = Self.starsPerUnit - stars.intersection(source.cells).count
            guard missing > 0 else { continue }
            let candidates = available.intersection(source.cells)
            let placements = placements(for: candidates.sorted(), count: missing)
            let possibleCells = Set(placements.flatMap { $0 })
            guard !possibleCells.isEmpty else { continue }

            for destination in units where destination.kind != source.kind {
                let destinationMissing = Self.starsPerUnit - stars.intersection(destination.cells).count
                guard missing == destinationMissing, possibleCells.isSubset(of: Set(destination.cells)) else {
                    continue
                }
                let blocked = available.intersection(destination.cells).subtracting(source.cells)
                if !blocked.isEmpty {
                    return makeHint(
                        "Zwei Gruppen teilen ihre Sterne",
                        "Alle noch fehlenden Sterne für \(source.name) müssen im Schnitt mit \(destination.name) stehen. Damit sind auch dort alle Plätze für Sterne vergeben.",
                        blocked, .excluded, possibleCells
                    )
                }
            }
        }
        return nil
    }

    private struct UnitOptions {
        struct Option {
            let cells: Set<Int>
            let neighbors: Set<Int>
        }

        let name: String
        let candidates: Set<Int>
        let options: [Option]
    }

    private func combinedHint(stars: Set<Int>, available: Set<Int>) -> Hint? {
        let groups: [UnitOptions] = units.compactMap { unit in
            let missing = Self.starsPerUnit - stars.intersection(unit.cells).count
            guard missing > 0 else { return nil }
            let candidates = available.intersection(unit.cells)
            let options = placements(for: candidates.sorted(), count: missing).map { cells in
                let blocked = cells.reduce(into: Set<Int>()) { $0.formUnion(neighbors[$1]) }
                return UnitOptions.Option(cells: Set(cells), neighbors: blocked)
            }
            return UnitOptions(name: unit.name, candidates: candidates, options: options)
        }

        for (index, first) in groups.enumerated() {
            for second in groups.dropFirst(index + 1) {
                if let hint = combinedHint(first, second) { return hint }
            }
        }
        return nil
    }

    private func combinedHint(_ first: UnitOptions, _ second: UnitOptions) -> Hint? {
        let shared = first.candidates.intersection(second.candidates)
        let candidates = first.candidates.union(second.candidates)
        var possible = Set<Int>()
        var required = candidates

        for left in first.options {
            let sharedStars = left.cells.intersection(shared)
            for right in second.options where right.cells.intersection(shared) == sharedStars {
                guard left.neighbors.isDisjoint(with: right.cells) else { continue }
                let together = left.cells.union(right.cells)
                possible.formUnion(together)
                required.formIntersection(together)
                if required.isEmpty && possible == candidates { return nil }
            }
        }

        guard !possible.isEmpty else { return nil }
        let explanation = "Betrachte \(first.name) und \(second.name) gemeinsam. "
        if !required.isEmpty {
            return makeHint(
                "Kombiniere zwei Gruppen",
                explanation + (required.count == 1
                    ? "In jeder Anordnung, die beide Gruppen erfüllt und genug Abstand lässt, steht auf dem markierten Feld ein Stern."
                    : "In jeder Anordnung, die beide Gruppen erfüllt und genug Abstand lässt, stehen Sterne auf den markierten Feldern."),
                required, .star, candidates
            )
        }
        return makeHint(
            "Kombiniere zwei Gruppen",
            explanation + "Die hervorgehobenen Felder bleiben bei jeder Anordnung frei, die beide Gruppen erfüllt und genug Abstand lässt.",
            candidates.subtracting(possible), .excluded, candidates
        )
    }

    private func makeHint(
        _ title: String,
        _ explanation: String,
        _ cells: some Sequence<Int>,
        _ mark: CellMark,
        _ context: Set<Int>
    ) -> Hint {
        Hint(
            title: title,
            explanation: explanation,
            changes: cells.sorted().map { CellChange(cell: $0, mark: mark) },
            context: context
        )
    }
}
