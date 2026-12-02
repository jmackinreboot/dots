import DotsCore
import Observation
import SwiftUI

enum Paper {
    static let sheet = Color(red: 0.98, green: 0.985, blue: 0.99)
    static let ink = Color(red: 0.16, green: 0.18, blue: 0.24)
    static func hand(_ size: CGFloat) -> Font { .custom("Noteworthy-Bold", size: size) }
}

enum Pen: String, CaseIterable, Identifiable {
    case blue, red, green, purple, orange, black
    var id: Self { self }
    var color: Color {
        switch self {
        case .blue: Color(red: 0.10, green: 0.33, blue: 0.80)
        case .red: Color(red: 0.82, green: 0.14, blue: 0.18)
        case .green: Color(red: 0.05, green: 0.50, blue: 0.28)
        case .purple: Color(red: 0.50, green: 0.20, blue: 0.70)
        case .orange: Color(red: 0.80, green: 0.38, blue: 0.02)
        case .black: Color(red: 0.13, green: 0.13, blue: 0.15)
        }
    }
}

struct Player: Identifiable {
    let id: Int
    var name = ""
    var pen: Pen
    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? "Player \(id + 1)" : trimmed
    }
}

enum BoardSize: Int, CaseIterable, Identifiable {
    case quick = 4, classic = 6, long = 9 // squares per side
    var id: Self { self }
    var label: String {
        let name = switch self { case .quick: "Quick"; case .classic: "Classic"; case .long: "Long" }
        return "\(name) (\(rawValue + 1) × \(rawValue + 1) dots)"
    }
}

/// Who's playing, with which pens, and the game in front of them.
@Observable
final class Table {
    var players = [Player(id: 0, pen: .blue), Player(id: 1, pen: .red)]
    var size = BoardSize.classic
    private(set) var game: Game?
    /// The last line closed a square, so the same player goes again.
    private(set) var goesAgain = false
    private var nextStarter = 0

    var canUndo: Bool { game?.moves.isEmpty == false }

    /// Starts a game. The starting player alternates each time.
    func start() {
        game = Game(rows: size.rawValue, cols: size.rawValue,
                    playerCount: players.count, startingPlayer: nextStarter)
        nextStarter = (nextStarter + 1) % players.count
        goesAgain = false
    }

    func play(_ edge: Line) {
        guard let closed = game?.play(edge) else { return }
        goesAgain = !closed.isEmpty
    }

    func undo() {
        game?.undo()
        goesAgain = false
    }

    func backToSetup() {
        game = nil
        nextStarter = 0
    }

    /// What to write inside a player's squares: their initial, or their number if initials clash.
    func mark(for player: Int) -> String {
        let initials = players.map { $0.displayName.prefix(1).uppercased() }
        return Set(initials).count == initials.count ? initials[player] : "\(player + 1)"
    }
}
