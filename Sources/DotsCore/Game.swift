/// A line between two neighbouring dots, named by its top/left dot.
public struct Line: Hashable, Codable, Sendable {
    public enum Direction: String, Codable, Sendable { case across, down }
    public var direction: Direction
    public var row: Int
    public var col: Int

    public init(_ direction: Direction, row: Int, col: Int) {
        self.direction = direction
        self.row = row
        self.col = col
    }
}

/// A square, named by its top-left dot.
public struct Box: Hashable, Codable, Sendable {
    public var row: Int
    public var col: Int

    public init(row: Int, col: Int) {
        self.row = row
        self.col = col
    }

    public var edges: [Line] {
        [Line(.across, row: row, col: col), Line(.across, row: row + 1, col: col),
         Line(.down, row: row, col: col), Line(.down, row: row, col: col + 1)]
    }
}

/// The complete rules of Dots. Knows nothing about the screen.
/// `moves` plus the initial settings fully describe a game.
public struct Game: Codable, Sendable {
    public static let playerRange = 2...5

    /// Board size in squares (one less than the number of dots).
    public let rows: Int
    public let cols: Int
    public let playerCount: Int
    public let startingPlayer: Int

    public private(set) var currentPlayer: Int
    public private(set) var moves: [Line] = []
    public private(set) var lines: [Line: Int] = [:]
    public private(set) var owners: [Box: Int] = [:]

    public init(rows: Int, cols: Int, playerCount: Int = 2, startingPlayer: Int = 0) {
        precondition(rows > 0 && cols > 0)
        precondition(Self.playerRange.contains(playerCount))
        precondition((0..<playerCount).contains(startingPlayer))
        self.rows = rows
        self.cols = cols
        self.playerCount = playerCount
        self.startingPlayer = startingPlayer
        currentPlayer = startingPlayer
    }

    public var isOver: Bool { owners.count == rows * cols }

    public var scores: [Int] {
        owners.values.reduce(into: Array(repeating: 0, count: playerCount)) { $0[$1] += 1 }
    }

    /// Everyone sharing the top score. More than one means a tie. Empty until the game ends.
    public var winners: [Int] {
        guard isOver, let best = scores.max() else { return [] }
        return scores.indices.filter { scores[$0] == best }
    }

    public func contains(_ edge: Line) -> Bool {
        switch edge.direction {
        case .across: (0...rows).contains(edge.row) && (0..<cols).contains(edge.col)
        case .down: (0..<rows).contains(edge.row) && (0...cols).contains(edge.col)
        }
    }

    public func canPlay(_ edge: Line) -> Bool { contains(edge) && lines[edge] == nil }

    /// Draws a line for the current player. Returns the squares it closed, or nil if
    /// the move isn't allowed. Closing a square keeps the turn; otherwise it passes on.
    @discardableResult
    public mutating func play(_ edge: Line) -> [Box]? {
        guard canPlay(edge) else { return nil }
        lines[edge] = currentPlayer
        moves.append(edge)

        let closed = boxes(touching: edge).filter { $0.edges.allSatisfy { lines[$0] != nil } }
        for box in closed { owners[box] = currentPlayer }
        if closed.isEmpty { currentPlayer = (currentPlayer + 1) % playerCount }
        return closed
    }

    /// Takes back the last line by replaying everything before it.
    public mutating func undo() {
        guard !moves.isEmpty else { return }
        var replay = Game(rows: rows, cols: cols, playerCount: playerCount, startingPlayer: startingPlayer)
        for move in moves.dropLast() { replay.play(move) }
        self = replay
    }

    private func boxes(touching edge: Line) -> [Box] {
        let before = edge.direction == .across
            ? Box(row: edge.row - 1, col: edge.col)
            : Box(row: edge.row, col: edge.col - 1)
        return [before, Box(row: edge.row, col: edge.col)].filter {
            (0..<rows).contains($0.row) && (0..<cols).contains($0.col)
        }
    }
}
