import SwiftUI

@main
struct DotsApp: App {
    @State private var table = Table()

    var body: some Scene {
        Window("Dots", id: "main") {
            Group {
                if table.game == nil { SetupView(table: table) } else { GameView(table: table) }
            }
            .frame(minWidth: 560, minHeight: 640)
            .background(Paper.sheet)
            .foregroundStyle(Paper.ink)
            .preferredColorScheme(.light) // it's a sheet of paper
        }
        .defaultSize(width: 720, height: 820)
        .commands {
            CommandGroup(replacing: .undoRedo) {
                Button("Undo Line") { table.undo() }
                    .keyboardShortcut("z")
                    .disabled(!table.canUndo)
            }
        }
    }
}
