// Run with: node --test Tests/web/*.test.js
const test = require('node:test');
const assert = require('node:assert/strict');
const { DotsGame, SHAPES } = require('../../docs/rules.js');

const shuffled = a => a.map(v => [Math.random(), v]).sort((x, y) => x[0] - y[0]).map(p => p[1]);
const every = fn => { for (const shape in SHAPES) for (const size of SHAPES[shape].sizes) fn(shape, size); };
const mid = (g, l) => { const { a, b } = g.board.lines[l], [p, q] = [g.board.dots[a], g.board.dots[b]]; return [(p[0] + q[0]) / 2, (p[1] + q[1]) / 2]; };

test('boards fit together: right counts, unit lines, no gaps', () => {
  const sides = { square: 4, triangle: 3, hexagon: 6 };
  every((shape, size) => {
    const { dots, lines, cells } = new DotsGame(shape, size).board;
    assert.equal(cells.length, size * size * (shape === 'triangle' ? 2 : 1));
    assert.equal(dots.length - lines.length + cells.length, 1); // Euler: one solid piece
    for (const c of cells) assert.equal(new Set(c.lines).size, sides[shape]);
    for (const { a, b, cells: n } of lines) {
      assert.ok(Math.abs(Math.hypot(dots[a][0] - dots[b][0], dots[a][1] - dots[b][1]) - 1) < 1e-9);
      assert.ok(n.length === 1 || n.length === 2);
    }
    // Every pair of dots 1 apart can be joined, so the rule stays "connect neighbours".
    let pairs = 0;
    dots.forEach((p, i) => dots.slice(i + 1).forEach(q => { if (Math.abs(Math.hypot(p[0] - q[0], p[1] - q[1]) - 1) < 1e-6) pairs++; }));
    assert.equal(pairs, lines.length);
  });
});
test('closing any shape scores, keeps the turn, and can be undone', () => {
  every((shape, size) => {
    const g = new DotsGame(shape, size, 3), sides = g.board.cells[0].lines;
    for (const l of sides.slice(0, -1)) assert.deepEqual(g.play(l), []);
    const player = g.currentPlayer;
    assert.deepEqual(g.play(sides.at(-1)), [0]);
    assert.equal(g.currentPlayer, player);
    assert.equal(g.scores[player], 1);
    const u = g.undone();
    assert.deepEqual([u.currentPlayer, u.scores], [player, [0, 0, 0]]);
  });
});
test('illegal moves change nothing', () => {
  const g = new DotsGame('square', 4);
  g.play(0);
  for (const l of [0, -1, 999, null, 'a,0,0']) assert.equal(g.play(l), null);
  assert.deepEqual([g.moves.length, g.currentPlayer], [1, 1]);
});
test('random games always fill the board', () => {
  every((shape, size) => { for (const players of [2, 3, 4, 5]) for (let i = 0; i < 5; i++) {
    const g = new DotsGame(shape, size, players);
    for (const l of shuffled([...g.board.lines.keys()])) {
      assert.equal(g.isOver, false);
      const before = g.currentPlayer, closed = g.play(l);
      assert.equal(g.currentPlayer, closed.length ? before : (before + 1) % players);
    }
    assert.ok(g.isOver && g.winners.length);
    assert.equal(g.scores.reduce((a, b) => a + b), g.board.cells.length);
  } });
});
test('every line can be clicked, or dragged from either end', () => {
  every((shape, size) => {
    const g = new DotsGame(shape, size);
    g.board.lines.forEach(({ a, b }, l) => {
      const [p, q] = [g.board.dots[a], g.board.dots[b]];
      const [x, y] = mid(g, l);
      assert.equal(g.lineAt(x, y), l);
      assert.equal(g.lineAt(x + .06, y - .06), l);
      assert.equal(g.lineFrom(...p, ...q), l);
      assert.equal(g.lineFrom(...q, ...p), l);
      assert.equal(g.lineFrom(p[0] + .1, p[1] - .1, x, y), l);
    });
    for (const d of g.board.dots) assert.equal(g.lineAt(...d), null);
    for (const c of g.board.cells) assert.equal(g.lineAt(...c.center), null);
  });
});
test('vague drags are ignored', () => {
  const g = new DotsGame('square', 4);
  for (const p of [[1, 1, 2, 2], [0, 0, -1, 0], [0, 0, 3, 0]]) assert.equal(g.lineFrom(...p), null);
});
