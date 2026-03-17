import SwiftUI

struct ZipGameView: View {
    @StateObject private var model: ZipGameModel
    @State private var gridSize: Int

    init() {
        let puzzle = ZipPuzzle(
            rows: 7,
            cols: 7,
            dots: [
                1: ZipCell(row: 0, col: 0),
                2: ZipCell(row: 6, col: 6),
                3: ZipCell(row: 5, col: 1),
                4: ZipCell(row: 2, col: 1),
                5: ZipCell(row: 4, col: 5),
                6: ZipCell(row: 3, col: 3),
                7: ZipCell(row: 1, col: 5),
                8: ZipCell(row: 3, col: 4)
            ]
        )
        _model = StateObject(wrappedValue: ZipGameModel(puzzle: puzzle))
        _gridSize = State(initialValue: puzzle.rows)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Grid")
                Spacer()
                Stepper("\(gridSize)×\(gridSize)", value: $gridSize, in: 4...12)
                    .labelsHidden()
                Text("\(gridSize)×\(gridSize)")
                    .monospacedDigit()
            }
            .padding(.horizontal, 16)

            ZipBoardView(model: model)
                .aspectRatio(1, contentMode: .fit)
                .padding(.horizontal, 16)

            HStack(spacing: 12) {
                Button("Reset Numbers") {
                    model.resetNumbers()
                }
                .buttonStyle(.bordered)

                Button("Clear") {
                    model.clearBoard()
                }
                .buttonStyle(.bordered)
                .disabled(model.path.isEmpty)

                Button("Undo") {
                    model.undo()
                }
                .buttonStyle(.bordered)
                .disabled(model.path.isEmpty)

                Button("Hint") {
                    model.setHint()
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.path.isEmpty || model.isComplete)
            }
            .padding(.horizontal, 16)

            if model.isComplete {
                Text("Completed")
                    .font(.headline)
                    .padding(.bottom, 8)
            }
        }
        .padding(.vertical, 16)
        .onChange(of: gridSize) { _, newValue in
            model.setGridSize(newValue)
        }
    }
}

private struct ZipBoardView: View {
    @ObservedObject var model: ZipGameModel

    private let gridLine = Color(white: 0.85)
    private let fillColor = Color(red: 120 / 255, green: 210 / 255, blue: 90 / 255)

    var body: some View {
        GeometryReader { geo in
            let cellSize = min(geo.size.width / CGFloat(model.puzzle.cols), geo.size.height / CGFloat(model.puzzle.rows))
            let boardSize = CGSize(width: cellSize * CGFloat(model.puzzle.cols), height: cellSize * CGFloat(model.puzzle.rows))
            let origin = CGPoint(
                x: (geo.size.width - boardSize.width) / 2,
                y: (geo.size.height - boardSize.height) / 2
            )

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(Color(white: 0.75), lineWidth: 2)
                    )

                ZStack(alignment: .topLeading) {
                    ForEach(0..<model.puzzle.rows, id: \.self) { r in
                        ForEach(0..<model.puzzle.cols, id: \.self) { c in
                            let cell = ZipCell(row: r, col: c)
                            Rectangle()
                                .fill(cellFill(for: cell))
                                .overlay(Rectangle().stroke(gridLine, lineWidth: 1))
                                .frame(width: cellSize, height: cellSize)
                                .position(
                                    x: origin.x + cellSize * (CGFloat(c) + 0.5),
                                    y: origin.y + cellSize * (CGFloat(r) + 0.5)
                                )
                                .animation(.default, value: model.path)
                                .animation(.default, value: model.hintCell)
                        }
                    }

                    ForEach(model.puzzle.dots.keys.sorted(), id: \.self) { n in
                        if let cell = model.puzzle.dots[n] {
                            let center = CGPoint(
                                x: origin.x + cellSize * (CGFloat(cell.col) + 0.5),
                                y: origin.y + cellSize * (CGFloat(cell.row) + 0.5)
                            )
                            ZStack {
                                Circle().fill(Color.black)
                                Text("\(n)")
                                    .foregroundStyle(Color.white)
                                    .font(.system(size: cellSize * 0.35, weight: .bold, design: .rounded))
                            }
                            .frame(width: cellSize * 0.62, height: cellSize * 0.62)
                            .position(center)
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if let cell = cellAt(point: value.location, in: geo.size, origin: origin, cellSize: cellSize) {
                                model.tryExtendPath(to: cell)
                            }
                        }
                )
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func cellFill(for cell: ZipCell) -> Color {
        if model.path.contains(cell) {
            return fillColor
        }
        if model.hintCell == cell {
            return fillColor.opacity(0.45)
        }
        return Color.white
    }

    private func cellAt(point: CGPoint, in containerSize: CGSize, origin: CGPoint, cellSize: CGFloat) -> ZipCell? {
        let x = point.x - origin.x
        let y = point.y - origin.y
        guard x >= 0, y >= 0 else { return nil }

        let col = Int(floor(x / cellSize))
        let row = Int(floor(y / cellSize))
        guard row >= 0, row < model.puzzle.rows, col >= 0, col < model.puzzle.cols else { return nil }
        return ZipCell(row: row, col: col)
    }
}

#Preview {
    ZipGameView()
}
