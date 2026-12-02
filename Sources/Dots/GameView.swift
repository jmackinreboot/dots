import DotsCore
import SwiftUI

struct GameView: View {
    let table: Table
    @State private var confirmingNewGame = false

    var body: some View {
        if let game = table.game {
            VStack(spacing: 16) {
                HStack(alignment: .top) {
                    ForEach(table.players) { player in
                        if player.id > 0 { Spacer() }
                        score(player, in: game)
                    }
                }
                .frame(maxWidth: 640)
                Text(status(game))
                    .font(Paper.hand(26))
                    .foregroundStyle(statusColor(game))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                BoardView(table: table, game: game)
                HStack {
                    Button("Undo Line") { table.undo() }.disabled(!table.canUndo)
                    Spacer()
                    Button("New Game…") {
                        if game.isOver || game.moves.isEmpty { table.backToSetup() } else { confirmingNewGame = true }
                    }
                    if game.isOver {
                        Button("Play Again") { table.start() }.keyboardShortcut(.defaultAction)
                    }
                }
                .controlSize(.large)
            }
            .padding(24)
            .confirmationDialog("Leave this game?", isPresented: $confirmingNewGame) {
                Button("Leave Game", role: .destructive) { table.backToSetup() }
                Button("Keep Playing", role: .cancel) {}
            } message: {
                Text("The squares on this board will be lost.")
            }
        }
    }

    private func score(_ player: Player, in game: Game) -> some View {
        let active = !game.isOver && game.currentPlayer == player.id
        return VStack(spacing: 0) {
            Text(player.displayName).font(Paper.hand(20)).lineLimit(1)
            Text("\(game.scores[player.id])").font(Paper.hand(44)).monospacedDigit()
            Capsule().frame(width: 72, height: 4).opacity(active ? 1 : 0)
        }
        .foregroundStyle(player.pen.color)
        .frame(maxWidth: 200)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(player.displayName), \(game.scores[player.id]) squares\(active ? ", their turn" : "")")
    }

    private func status(_ game: Game) -> String {
        if game.isOver {
            let names = game.winners.map { table.players[$0].displayName }
            return names.count == 1 ? "\(names[0]) wins!" : "It's a tie!"
        }
        let name = table.players[game.currentPlayer].displayName
        return table.goesAgain ? "\(name) goes again!" : "\(name)'s turn"
    }

    private func statusColor(_ game: Game) -> Color {
        if game.isOver {
            return game.winners.count == 1 ? table.players[game.winners[0]].pen.color : Paper.ink
        }
        return table.players[game.currentPlayer].pen.color
    }
}
