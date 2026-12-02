import XCTest
@testable import DotsCore

final class GameTests: XCTestCase {
    private func allEdges(_ g: Game) -> [Line] {
        (0...g.rows).flatMap { r in (0...g.cols).flatMap { c in
            [Line(.across, row: r, col: c), Line(.down, row: r, col: c)]
        } }.filter(g.contains)
    }

    func testTurnPassesWhenNoSquareCloses() {
        var g = Game(rows: 2, cols: 2)
        XCTAssertEqual(g.play(Line(.across, row: 0, col: 0)), [])
        XCTAssertEqual(g.currentPlayer, 1)
    }

    func testClosingASquareScoresForTheCloserAndKeepsTheTurn() {
        var g = Game(rows: 2, cols: 2)
        let edges = Box(row: 0, col: 0).edges
        for e in edges.dropLast() { g.play(e) }
        XCTAssertEqual(g.currentPlayer, 1)
        XCTAssertEqual(g.play(edges[3]), [Box(row: 0, col: 0)])
        XCTAssertEqual(g.scores, [0, 1])
        XCTAssertEqual(g.currentPlayer, 1)
    }

    func testOneLineCanCloseTwoSquares() {
        var g = Game(rows: 1, cols: 2)
        let middle = Line(.down, row: 0, col: 1)
        for e in allEdges(g) where e != middle { g.play(e) }
        XCTAssertEqual(g.play(middle)?.count, 2)
        XCTAssertTrue(g.isOver)
        XCTAssertEqual(g.scores.reduce(0, +), 2)
        XCTAssertEqual(g.winners.count, 1)
    }

    func testIllegalMovesChangeNothing() {
        var g = Game(rows: 2, cols: 2)
        let e = Line(.across, row: 0, col: 0)
        g.play(e)
        XCTAssertNil(g.play(e))
        XCTAssertNil(g.play(Line(.across, row: 0, col: 2)))
        XCTAssertNil(g.play(Line(.down, row: -1, col: 0)))
        XCTAssertEqual(g.moves, [e])
        XCTAssertEqual(g.currentPlayer, 1)
    }

    func testUndoRestoresScoreAndTurn() {
        var g = Game(rows: 1, cols: 1, startingPlayer: 1)
        for e in Box(row: 0, col: 0).edges { g.play(e) }
        XCTAssertEqual(g.scores, [1, 0])
        g.undo()
        XCTAssertEqual(g.scores, [0, 0])
        XCTAssertEqual(g.currentPlayer, 0)
        XCTAssertFalse(g.isOver)
        for _ in 0..<5 { g.undo() }
        XCTAssertEqual(g.currentPlayer, 1)
    }

    func testRandomGamesAlwaysFillTheBoard() {
        for players in Game.playerRange {
            for _ in 0..<50 {
                var g = Game(rows: 4, cols: 5, playerCount: players)
                let edges = allEdges(g).shuffled()
                XCTAssertEqual(edges.count, 49)
                for e in edges {
                    XCTAssertFalse(g.isOver)
                    let before = g.currentPlayer
                    let closed = g.play(e)!
                    XCTAssertEqual(g.currentPlayer, closed.isEmpty ? (before + 1) % players : before)
                }
                XCTAssertTrue(g.isOver)
                XCTAssertEqual(g.scores.reduce(0, +), 20)
                XCTAssertFalse(g.winners.isEmpty)
            }
        }
    }

    func testTie() {
        // Two separate squares' worth of play, one each, found by search over random games.
        let tied = (0..<2000).lazy.map { _ -> Game in
            var g = Game(rows: 2, cols: 2)
            for e in self.allEdges(g).shuffled() { g.play(e) }
            return g
        }.first { $0.scores == [2, 2] }
        XCTAssertEqual(tied?.winners, [0, 1])
    }

    func testClicks() {
        let g = Game(rows: 3, cols: 3)
        XCTAssertEqual(g.edge(atX: 1.5, y: 0.1), Line(.across, row: 0, col: 1))
        XCTAssertEqual(g.edge(atX: 1.5, y: -0.1), Line(.across, row: 0, col: 1))
        XCTAssertEqual(g.edge(atX: 2.9, y: 2.5), Line(.down, row: 2, col: 3))
        XCTAssertNil(g.edge(atX: 1.5, y: 1.5))
        XCTAssertNil(g.edge(atX: 1.05, y: 1.05))
        XCTAssertNil(g.edge(atX: 3.5, y: 1))
    }

    func testDrags() {
        let g = Game(rows: 3, cols: 3)
        XCTAssertEqual(g.edge(fromX: 1, y: 1, toX: 2, y: 1.1), Line(.across, row: 1, col: 1))
        XCTAssertEqual(g.edge(fromX: 1, y: 1, toX: 0.1, y: 1), Line(.across, row: 1, col: 0))
        XCTAssertEqual(g.edge(fromX: 1, y: 1, toX: 1, y: 0), Line(.down, row: 0, col: 1))
        XCTAssertNil(g.edge(fromX: 1, y: 1, toX: 2, y: 2))
        XCTAssertNil(g.edge(fromX: 0, y: 0, toX: -1, y: 0))
        XCTAssertNil(g.edge(fromX: 0, y: 0, toX: 3, y: 0))
    }
}
