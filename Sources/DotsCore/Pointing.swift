/// Turns pointer positions into lines. Coordinates are in squares, with the
/// top-left dot at (0, 0), so this works at any board size on any screen.
extension Game {
    /// The line a click lands on, or nil in the middle of a square or right on a dot.
    public func edge(atX x: Double, y: Double) -> Line? {
        let offX = abs(x - x.rounded()), offY = abs(y - y.rounded())
        guard min(offX, offY) < 0.35, max(offX, offY) > 0.12 else { return nil }
        let edge = offY < offX
            ? Line(.across, row: Int(y.rounded()), col: Int(x.rounded(.down)))
            : Line(.down, row: Int(y.rounded(.down)), col: Int(x.rounded()))
        return contains(edge) ? edge : nil
    }

    /// The line meant by pressing at one point and releasing at another. Pulling from
    /// a dot toward its neighbour joins them; anything else counts as a click.
    public func edge(fromX x0: Double, y y0: Double, toX x1: Double, y y1: Double) -> Line? {
        let dx = x1 - x0, dy = y1 - y0
        let length = max(abs(dx), abs(dy))
        let col = Int(x0.rounded()), row = Int(y0.rounded())
        let startsOnDot = abs(x0 - x0.rounded()) < 0.3 && abs(y0 - y0.rounded()) < 0.3
        guard startsOnDot, length > 0.35 else { return edge(atX: x1, y: y1) }
        // Too diagonal or too long to be sure which neighbour was meant.
        guard length < 1.6, min(abs(dx), abs(dy)) < length * 0.6 else { return nil }
        let edge = abs(dx) > abs(dy)
            ? Line(.across, row: row, col: dx > 0 ? col : col - 1)
            : Line(.down, row: dy > 0 ? row : row - 1, col: col)
        return contains(edge) ? edge : nil
    }
}
