import Foundation
import Combine

struct ZipCell: Hashable {
    let row: Int
    let col: Int
}

struct ZipPuzzle {
    var rows: Int
    var cols: Int
    var dots: [Int: ZipCell]

    var maxDot: Int { dots.keys.max() ?? 0 }
}

@MainActor
final class ZipGameModel: ObservableObject {
    @Published private(set) var puzzle: ZipPuzzle

    @Published private(set) var path: [ZipCell] = []
    @Published private(set) var nextRequiredDot: Int
    @Published var hintCell: ZipCell?

    init(puzzle: ZipPuzzle) {
        self.puzzle = puzzle
        self.nextRequiredDot = 1
    }

    var isComplete: Bool {
        nextRequiredDot == puzzle.maxDot + 1 && path.count == puzzle.rows * puzzle.cols
    }

    func clearBoard() {
        path = []
        nextRequiredDot = 1
        hintCell = nil
    }

    func resetNumbers() {
        let dotCount = max(1, puzzle.maxDot)
        puzzle.dots = generateSolvableDots(size: puzzle.rows, dotCount: dotCount)
        clearBoard()
    }

    func setGridSize(_ size: Int) {
        let clampedSize = max(2, size)
        let previousDotCount = puzzle.maxDot
        let newDotCount = max(1, min(previousDotCount, clampedSize * clampedSize))

        puzzle.rows = clampedSize
        puzzle.cols = clampedSize

        puzzle.dots = generateSolvableDots(size: clampedSize, dotCount: newDotCount)
        clearBoard()
    }

    private func generateSolvableDots(size: Int, dotCount: Int) -> [Int: ZipCell] {
        let n = max(2, size)
        let k = max(1, min(dotCount, n * n))

        var path = generateHamiltonianPath(size: n)
        path = randomlyTransform(path: path, size: n)

        var dots: [Int: ZipCell] = [:]
        if k == 1 {
            dots[1] = path.first
            return dots
        }

        let lastIndex = max(0, path.count - 1)
        for number in 1...k {
            let t = Double(number - 1) / Double(k - 1)
            let idx = Int((Double(lastIndex) * t).rounded())
            dots[number] = path[min(max(idx, 0), lastIndex)]
        }
        return dots
    }

    private func generateHamiltonianPath(size: Int) -> [ZipCell] {
        let n = max(2, size)
        var path: [ZipCell] = []
        path.reserveCapacity(n * n)

        for r in 0..<n {
            if r % 2 == 0 {
                for c in 0..<n {
                    path.append(ZipCell(row: r, col: c))
                }
            } else {
                for c in (0..<n).reversed() {
                    path.append(ZipCell(row: r, col: c))
                }
            }
        }
        return path
    }

    private func randomlyTransform(path: [ZipCell], size: Int) -> [ZipCell] {
        let n = max(2, size)
        let rotation = Int.random(in: 0..<4)
        let flipH = Bool.random()
        let flipV = Bool.random()
        let reverse = Bool.random()

        func rotate(_ cell: ZipCell, times: Int) -> ZipCell {
            var r = cell.row
            var c = cell.col
            for _ in 0..<times {
                let nr = c
                let nc = (n - 1) - r
                r = nr
                c = nc
            }
            return ZipCell(row: r, col: c)
        }

        var out = path.map { cell -> ZipCell in
            var t = rotate(cell, times: rotation)
            if flipH { t = ZipCell(row: t.row, col: (n - 1) - t.col) }
            if flipV { t = ZipCell(row: (n - 1) - t.row, col: t.col) }
            return t
        }

        if reverse {
            out.reverse()
        }
        return out
    }

    func undo() {
        guard !path.isEmpty else { return }
        path.removeLast()
        recomputeNextRequiredDot()
        hintCell = nil
    }

    func beginIfPossible(at cell: ZipCell) {
        guard path.isEmpty else { return }
        guard puzzle.dots[1] == cell else { return }
        path = [cell]
        nextRequiredDot = 2
        hintCell = nil
    }

    func tryExtendPath(to cell: ZipCell) {
        hintCell = nil

        if path.isEmpty {
            beginIfPossible(at: cell)
            return
        }

        guard let last = path.last else { return }

        if let existingIndex = path.firstIndex(of: cell) {
            if existingIndex < path.count - 1 {
                let canBacktrack: Bool
                if existingIndex == path.count - 2 {
                    canBacktrack = true
                } else {
                    canBacktrack = isAdjacent(a: last, b: cell)
                }

                if canBacktrack {
                    path = Array(path.prefix(existingIndex + 1))
                    recomputeNextRequiredDot()
                }
            }
            return
        }
        guard isAdjacent(a: last, b: cell) else { return }

        if let requiredCell = puzzle.dots[nextRequiredDot] {
            if cell == requiredCell {
                path.append(cell)
                nextRequiredDot += 1
                return
            }

            if puzzle.dots.values.contains(cell) {
                return
            }
        }

        path.append(cell)
    }

    func computeHint() -> ZipCell? {
        guard !path.isEmpty, let head = path.last else { return nil }
        guard let target = puzzle.dots[nextRequiredDot] else { return nil }

        let candidates = neighbors(of: head)
            .filter { isInBounds($0) }
            .filter { !path.contains($0) }
            .filter { candidate in
                if puzzle.dots.values.contains(candidate) {
                    return candidate == target
                }
                return true
            }

        return candidates.min { a, b in
            manhattan(a, target) < manhattan(b, target)
        }
    }

    func setHint() {
        hintCell = computeHint()
    }

    private func recomputeNextRequiredDot() {
        var required = 1
        for cell in path {
            if puzzle.dots[required] == cell {
                required += 1
            }
        }
        nextRequiredDot = required
    }

    private func isAdjacent(a: ZipCell, b: ZipCell) -> Bool {
        let dr = abs(a.row - b.row)
        let dc = abs(a.col - b.col)
        return (dr == 1 && dc == 0) || (dr == 0 && dc == 1)
    }

    private func neighbors(of cell: ZipCell) -> [ZipCell] {
        [
            ZipCell(row: cell.row - 1, col: cell.col),
            ZipCell(row: cell.row + 1, col: cell.col),
            ZipCell(row: cell.row, col: cell.col - 1),
            ZipCell(row: cell.row, col: cell.col + 1)
        ]
    }

    private func isInBounds(_ cell: ZipCell) -> Bool {
        cell.row >= 0 && cell.row < puzzle.rows && cell.col >= 0 && cell.col < puzzle.cols
    }

    private func manhattan(_ a: ZipCell, _ b: ZipCell) -> Int {
        abs(a.row - b.row) + abs(a.col - b.col)
    }
}
