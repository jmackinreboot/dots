import DotsCore
import SwiftUI

struct BoardView: View {
    let table: Table
    let game: Game
    @State private var preview: Line?

    var body: some View {
        GeometryReader { geo in
            // Half a square of margin on every side keeps the outer dots easy to hit.
            let cell = min(geo.size.width / CGFloat(game.cols + 1), geo.size.height / CGFloat(game.rows + 1))
            let width = cell * CGFloat(game.cols + 1), height = cell * CGFloat(game.rows + 1)
            board(cell: cell)
                .frame(width: width, height: height)
                .contentShape(Rectangle())
                .gesture(pen(cell: cell))
                .onContinuousHover { phase in
                    if case .active(let p) = phase {
                        let (x, y) = units(p, cell)
                        preview = game.edge(atX: x, y: y)
                    } else {
                        preview = nil
                    }
                }
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }

    private func board(cell: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(game.owners.keys), id: \.self) { box in
                let owner = game.owners[box]!
                let color = table.players[owner].pen.color
                ZStack {
                    Drawn(shape: Scribble(seed: box.row * 31 + box.col), delay: 0.15, duration: 0.45,
                          color: color.opacity(0.35), width: cell * 0.06)
                    Text(table.mark(for: owner)).font(Paper.hand(cell * 0.42)).foregroundStyle(color)
                }
                .frame(width: cell, height: cell)
                .offset(x: (CGFloat(box.col) + 0.5) * cell, y: (CGFloat(box.row) + 0.5) * cell)
            }
            if let preview, !game.isOver, game.canPlay(preview) {
                line(preview, cell)
                    .stroke(table.players[game.currentPlayer].pen.color.opacity(0.3),
                            style: StrokeStyle(lineWidth: cell * 0.08, lineCap: .round))
            }
            ForEach(Array(game.lines.keys), id: \.self) { edge in
                let isLast = edge == game.moves.last && !game.isOver
                Drawn(shape: line(edge, cell), delay: 0, duration: 0.18,
                      color: table.players[game.lines[edge]!].pen.color,
                      width: cell * (isLast ? 0.11 : 0.065))
            }
            Canvas { context, _ in
                let r = max(3.5, cell * 0.07)
                for row in 0...game.rows {
                    for col in 0...game.cols {
                        let c = CGPoint(x: (CGFloat(col) + 0.5) * cell, y: (CGFloat(row) + 0.5) * cell)
                        context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                                     with: .color(Paper.ink))
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Board, \(game.lines.count) lines drawn")
    }

    /// Click between two dots, or press on one dot and pull to the next.
    private func pen(cell: CGFloat) -> some Gesture {
        func target(_ drag: DragGesture.Value) -> Line? {
            let (x0, y0) = units(drag.startLocation, cell), (x1, y1) = units(drag.location, cell)
            return game.edge(fromX: x0, y: y0, toX: x1, y: y1)
        }
        return DragGesture(minimumDistance: 0)
            .onChanged { preview = target($0) }
            .onEnded { drag in
                preview = nil
                if let edge = target(drag) { table.play(edge) }
            }
    }

    private func units(_ p: CGPoint, _ cell: CGFloat) -> (Double, Double) {
        (p.x / cell - 0.5, p.y / cell - 0.5)
    }

    private func line(_ edge: Line, _ cell: CGFloat) -> PenLine { PenLine(edge: edge, cell: cell) }
}

/// A stroke that draws itself when it first appears.
private struct Drawn<S: Shape>: View {
    let shape: S
    let delay: Double
    let duration: Double
    let color: Color
    let width: CGFloat
    @State private var progress: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        shape.trim(from: 0, to: progress)
            .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            .onAppear {
                if reduceMotion { progress = 1 } else {
                    withAnimation(.easeOut(duration: duration).delay(delay)) { progress = 1 }
                }
            }
    }
}

/// A repeatable pseudo-random wobble in -1...1, so strokes look hand-drawn but never jitter.
private func wobble(_ seed: Int) -> CGFloat {
    let v = sin(Double(seed) * 12.9898 + 4.1) * 43758.5453
    return CGFloat((v - v.rounded(.down)) * 2 - 1)
}

private struct PenLine: Shape {
    let edge: Line
    let cell: CGFloat

    func path(in _: CGRect) -> Path {
        let across = edge.direction == .across
        let seed = edge.row * 101 + edge.col * 7 + (across ? 0 : 5003)
        let start = CGPoint(x: (CGFloat(edge.col) + 0.5) * cell, y: (CGFloat(edge.row) + 0.5) * cell)
        func point(_ along: CGFloat, _ off: CGFloat) -> CGPoint {
            across ? CGPoint(x: start.x + along * cell, y: start.y + off * cell)
                   : CGPoint(x: start.x + off * cell, y: start.y + along * cell)
        }
        var path = Path()
        path.move(to: start)
        path.addCurve(to: point(1, 0),
                      control1: point(0.33, wobble(seed) * 0.05), control2: point(0.67, wobble(seed + 1) * 0.05))
        return path
    }
}

/// Diagonal back-and-forth colouring that fills a square.
private struct Scribble: Shape {
    let seed: Int

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: rect.width * 0.12, dy: rect.height * 0.12)
        let passes = 15
        var path = Path()
        path.move(to: r.origin)
        for i in 1...passes {
            // Walk the anti-diagonals from the top-left corner to the bottom-right one.
            let t = 2 * CGFloat(i) / CGFloat(passes + 1) + wobble(seed * 17 + i) * 0.03
            let low = max(0, t - 1), high = min(1, t)
            let (x, y) = i.isMultiple(of: 2) ? (low, high) : (high, low)
            path.addLine(to: CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height))
        }
        path.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        return path
    }
}
