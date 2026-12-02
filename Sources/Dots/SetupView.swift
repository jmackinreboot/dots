import SwiftUI

struct SetupView: View {
    @Bindable var table: Table

    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 4) {
                Text("Dots").font(Paper.hand(72))
                Text("Connect two dots. Close a square, keep it, and go again.")
                    .font(.title3)
            }
            VStack(alignment: .leading, spacing: 20) {
                ForEach($table.players) { $player in
                    HStack(spacing: 16) {
                        TextField("Player \(player.id + 1)", text: $player.name)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 180)
                            .accessibilityLabel("Player \(player.id + 1) name")
                        penPicker($player)
                    }
                }
            }
            .controlSize(.large)
            Picker("Board", selection: $table.size) {
                ForEach(BoardSize.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.radioGroup)
            Button("Start Game") { table.start() }
                .keyboardShortcut(.defaultAction)
                .controlSize(.extraLarge)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func penPicker(_ player: Binding<Player>) -> some View {
        HStack(spacing: 8) {
            ForEach(Pen.allCases) { pen in
                let chosen = player.wrappedValue.pen == pen
                let taken = table.players.contains { $0.id != player.wrappedValue.id && $0.pen == pen }
                Button { player.wrappedValue.pen = pen } label: {
                    Circle().fill(pen.color)
                        .frame(width: 24, height: 24)
                        .padding(4)
                        .overlay { if chosen { Circle().stroke(Paper.ink, lineWidth: 2) } }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(taken)
                .opacity(taken ? 0.2 : 1)
                .help(taken ? "The other player has this pen" : pen.rawValue.capitalized)
                .accessibilityLabel("\(pen.rawValue) pen")
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
    }
}
